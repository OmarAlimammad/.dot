// PreviewPart.qml — what the selected row of the menu is (Search.qml), in the
// half on its right: a picture, the start of a text, a PDF's first
// page, a frame of a video, what's in a folder, all of a copied text.
// In a search that half is only there while the row has something to show, and
// comes once you stop typing (`steady`: a list that always has it).
//
// Rows say what to look at (Menus.qml: `peek`): { kind, key } and
//   file    path        clip  id, picture        text  text, code
//   colour  colour
// The first two are read by scripts/preview.sh, a moment after the selection
// rests on them. Until that's in, the last one stays: nothing blinks. Files
// are only looked at while the menu is open.

import QtQuick
import Quickshell
import Quickshell.Io
import "calendar.js" as C
import "code.js" as Code

Item {
  id: root

  property var item: null                // the selected row
  property bool steady: false
  property var hints: []                 // [key, what it does], at the bottom

  readonly property var peek: item?.peek ?? null
  readonly property string key: peek?.key ?? ""
  // what's drawn: { kind, title, about, text, code, styled, source, w, h, rough, page, colour }
  property var now: null
  readonly property bool shown: now !== null && key !== ""
  readonly property bool more: flick.contentHeight > flick.height + 1
  function scroll(n) { flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, flick.contentY + n * flick.height * 0.8)) }

  visible: shown

  onKeyChanged: {
    slow.stop()
    soon.stop()
    if (!peek) { now = null; return }
    const reads = peek.kind === "file" || peek.kind === "clip"
    const waits = now === null && !steady
    if (reads || waits) { soon.interval = waits ? 180 : 40; soon.restart() }
    else look()
  }
  function look() {
    if (peek.kind === "file" || peek.kind === "clip") { slow.restart(); ask(); return }
    show({ kind: peek.kind, title: peek.kind === "colour" ? peek.colour : "", about: "",
           text: peek.text ?? "", code: peek.code === true, styled: peek.code ? Code.styled(peek.text, palette) : "", colour: peek.colour })
  }
  // as nvim colours it
  readonly property var palette: ({ keyword: String(Theme.redB), type: String(Theme.yellowB), string: String(Theme.greenB), number: String(Theme.purpleB),
    comment: String(Theme.gray), call: String(Theme.greenB), directive: String(Theme.aquaB), operator: String(Theme.orangeB) })
  function show(x) { now = x; flick.contentY = 0 }

  // ── reading ───────────────────────────────────────────────────────────────
  Timer { id: soon; onTriggered: root.look() }
  // it takes a while (a video): its name at least, or a copied picture's thumbnail
  Timer {
    id: slow
    interval: 250
    onTriggered: {
      const m = root.peek?.picture && root.item.image ? root.item.title.match(/(\d+)×(\d+)/) : null
      root.show(m ? { kind: "picture", source: root.item.image, rough: true, w: Number(m[1]), h: Number(m[2]) } : root.named({ kind: "none" }, []))
    }
  }
  function ask() {
    if (read.running) { read.cut = true; read.signal(15); return }       // asks again once it's gone
    if (!peek || (peek.kind !== "file" && peek.kind !== "clip")) return
    read.asked = key
    read.cut = false
    read.command = [Quickshell.shellPath("scripts/preview.sh")].concat(
      peek.kind === "file" ? ["file", peek.path] : ["clip", peek.id, peek.picture ? "picture" : "text"])
    read.running = true
  }
  Process {
    id: read
    property string asked: ""
    property bool cut: false
    stdout: StdioCollector { id: said }
    onExited: {
      if (cut || asked !== root.key) { if (!soon.running) root.ask(); return }
      slow.stop()
      const at = said.text.indexOf("\n")
      const f = said.text.slice(0, at).split("\t")
      if (at < 0) return
      root.show(root.named({
        kind: f[0], text: said.text.slice(at + 1).replace(/\n+$/, ""), page: f[0] === "page",
        w: Number(f[3]), h: Number(f[4]),
        // the date is part of the address: a changed file is another picture
        source: f[6] ? "file://" + f[6].split("/").map(encodeURIComponent).join("/") + "?" + f[2] : "",
      }, f))
    }
  }
  // a file's name, and what there is to say about it
  function named(x, f) {
    // (a copied file has a date too, a copied text hasn't)
    if (peek.kind !== "file" && !f[2]) return x
    let path = peek.path ?? item.title.replace(/^file:\/\//, ""), dir = peek.dir
    if (dir === undefined) {
      try { path = decodeURIComponent(path) } catch (e) {}
      dir = path.replace(/\/[^\/]*$/, "").replace(Quickshell.env("HOME"), "~")
    }
    const parts = []
    if (x.kind === "folder") parts.push(f[5] === "0" ? "empty" : f[5] === "1" ? "1 thing in it" : f[5] + " things in it")
    else if (f[1]) parts.push(size(Number(f[1])))
    if (x.w > 0) parts.push(x.w + "×" + x.h)
    if (x.kind !== "folder" && f[5]) parts.push(x.page || /^\d+$/.test(f[5]) ? f[5] + (f[5] === "1" ? " page" : " pages") : length(Number(f[5])))
    if (f[2]) {
      const day = C.key(new Date(Number(f[2]) * 1000)), ago = C.between(day, Cal.today)
      parts.push("changed " + (ago >= 0 && ago < 14 ? C.days(Cal.today, day) : Qt.formatDate(C.date(day), "d MMM yyyy")))
    }
    x.title = path.split("/").pop()
    x.about = dir + (parts.length > 0 ? "\n" + parts.join(", ") : "")
    // prose is wrapped, code isn't
    x.code = !/\.(txt|md|markdown|rst|org|log|tex)$/i.test(x.title)
    return x
  }
  function size(n) {
    if (n < 1000) return n + (n === 1 ? " byte" : " bytes")
    let i = -1
    do { n /= 1000; i++ } while (n >= 999.5 && i < 3)
    return (n < 10 ? n.toFixed(1) : Math.round(n)) + " " + ["kB", "MB", "GB", "TB"][i]
  }
  function length(s) {
    s = Math.round(s)
    const two = n => String(n).padStart(2, "0")
    return s >= 3600 ? Math.floor(s / 3600) + ":" + two(Math.floor(s / 60) % 60) + ":" + two(s % 60) : Math.floor(s / 60) + ":" + two(s % 60)
  }

  // ── drawing ───────────────────────────────────────────────────────────────
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.AllButtons
    hoverEnabled: true
    onWheel: w => { flick.contentY = Math.max(0, Math.min(Math.max(0, flick.contentHeight - flick.height), flick.contentY - w.angleDelta.y / 2)) }
  }

  Column {
    id: head
    x: Theme.sp.lg
    y: Theme.sp.lg
    width: parent.width - 2 * Theme.sp.lg
    spacing: Theme.sp.sm

    // as big as it fits, but no bigger than it is; a page from the top, to be readable
    Item {
      id: frame
      readonly property bool ready: picture.status === Image.Ready && !root.now?.rough
      readonly property real w: ready ? picture.implicitWidth : root.now?.w ?? 0
      readonly property real h: ready ? picture.implicitHeight : root.now?.h ?? 0
      readonly property int most: 300
      visible: !!root.now?.source
      width: parent.width
      readonly property bool page: root.now?.page ?? false
      readonly property real by: w > 0 && h > 0 ? page ? width / w : Math.min(1, width / w, most / h) : 0
      height: page ? most : by > 0 ? Math.round(h * by) + Theme.sp.xs : 0
      clip: true
      Image {
        id: picture
        width: Math.round(frame.w * frame.by)
        height: Math.round(frame.h * frame.by)
        source: root.now?.source ?? ""
        sourceSize.width: 2 * frame.width
        fillMode: Image.Stretch            // the size is worked out above; fitting it here too would be a loop
        asynchronous: true
        autoTransform: true
        cache: false
        mipmap: true
      }
    }
    Rectangle {
      visible: root.now?.kind === "colour"
      width: parent.width
      height: 160
      color: root.now?.colour ?? "transparent"
    }
    Label {
      visible: text !== ""
      width: parent.width
      text: root.now?.title ?? ""
      color: Theme.textHi
      font.pixelSize: 15
      wrapMode: Text.WrapAtWordBoundaryOrAnywhere
      maximumLineCount: 2
    }
    Label {
      visible: text !== ""
      width: parent.width
      text: root.now?.about ?? ""
      color: Theme.textMid
      font.pixelSize: Theme.textSm
      lineHeight: 1.3
      wrapMode: Text.WrapAtWordBoundaryOrAnywhere
      maximumLineCount: 4
    }
  }

  Flickable {
    id: flick
    readonly property bool alone: head.height === 0
    anchors { left: head.left; right: head.right; top: parent.top; topMargin: Theme.sp.lg + (alone ? 0 : head.height + Theme.sp.md); bottom: keys.top; bottomMargin: Theme.sp.md }
    contentHeight: body.height
    interactive: false                   // the wheel, or Ctrl + D / U
    clip: true
    Label {
      id: body
      width: flick.width
      text: root.now?.styled || (root.now?.text ?? "")
      textFormat: root.now?.styled ? Text.StyledText : Text.PlainText
      font.pixelSize: Theme.textSm
      lineHeight: 1.25
      wrapMode: root.now?.code || root.now?.kind === "folder" ? Text.NoWrap : Text.Wrap
      elide: Text.ElideNone
    }
  }

  // the keys, or nobody would know
  Row {
    id: keys
    x: Theme.sp.lg
    anchors { bottom: parent.bottom; bottomMargin: Theme.sp.lg }
    spacing: 20
    Repeater {
      model: root.hints.concat(!root.more ? [] : flick.atYEnd ? [["Ctrl U", "back up"]] : [["Ctrl D", "more"]])
      Row {
        required property var modelData
        spacing: Theme.sp.sm
        Label { text: modelData[0]; font.pixelSize: Theme.textSm }
        Label { text: modelData[1]; color: Theme.textLow; font.pixelSize: Theme.textSm }
      }
    }
  }
}
