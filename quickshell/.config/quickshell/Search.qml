// Search.qml — the menu, in the middle of the screen (what's in it: Menus.qml). A
// few rows, each opens a list; or type, that searches everything in them. When
// the selected row is something to look at, a second half on the right shows it
// (PreviewPart.qml).
//
//   ↑ ↓             move (also Ctrl + J / K, Ctrl + P / N, PgUp / PgDn)
//   → / Enter       open the list; Enter / click: do it
//   ← / Backspace   on an empty line: back (also Shift + Tab)
//   type            search; the rest of the best match shows in gray, → takes it
//   Ctrl + Enter    an app: a new window; a file: its folder
//   Ctrl + 1 … 9    that row
//   ← →             along a line of emoji, and in their grid
//   Tab             only this kind of thing, for what's typed
//   Ctrl + D / U    more of a long preview, and back up
//   Esc             clears the line, then closes; a click outside closes
//   Ctrl + T        clipboard: move the text to the templates
//   Del             templates, timers: delete the selected one
//   +               timers: a minute more (five, once the time is up)
//
// A contest is a form instead: ↑ ↓, Tab and Enter go from line to line, ← → pick
// a usual value, typing replaces it, Enter twice on "Start now" starts it. The
// planned ones are below: Enter changes one, Esc leaves it as it was.
//
// It fades in where it is, growing a little, and can be typed into from the
// first moment: the window is always loaded, only hidden (shell.qml). The left
// half is centred, and a shorter list ends higher, so the line you type in never
// moves, with the right half or without. Inside, nothing glides. The rows are a fixed set, filled with
// the results from `first` on, so typing never builds anything.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: win

  required property Reveal reveal

  readonly property string shape: Menus.shape
  readonly property bool texts: shape === "texts"      // the clipboard, the templates
  readonly property bool pictured: !texts && items.some(it => !!it.image)
  readonly property bool grid: shape === "grid"
  readonly property bool form: shape === "form"        // a contest: when, how long, where
  readonly property var items: Menus.items
  readonly property var on: items[current] ?? null
  property int current: 0
  property int first: 0                 // the row at the top (in the grid: a row of cells)
  property int pick: 0                  // which of a line of emoji
  property bool numbers: false          // Ctrl is held

  // ── sizes ──
  // everywhere the same: going in and out must not make it jump
  readonly property int cardW: 440       // the left half: the line and the list
  readonly property int sideW: 400       // the right half
  // The lists of things to look at always have it, so it doesn't come and go
  // from row to row; a search only while its row has something to show.
  readonly property bool viewing: ["files", "clipboard", "templates", "wallpaper"].includes(Menus.scope)
  readonly property bool wide: viewing && items.length > 0 || preview.shown
  readonly property int cardH: head + Math.max(most * rowH, gridRows * cell) + pad
  readonly property int head: 56
  readonly property int pad: Theme.sp.sm
  readonly property int rowH: 42
  readonly property int most: 10         // the menu itself has that many
  readonly property int listW: cardW - 2 * pad
  readonly property int cols: 9
  readonly property int cell: 47
  readonly property int gridRows: 7
  readonly property int lines: grid ? Math.ceil(items.length / cols) : items.length
  readonly property int fits: grid ? gridRows : most         // … of those at once
  readonly property int bodyH: form ? lined.height + pad
                             : grid ? gridRows * cell + pad
                             : items.length > 0 ? Math.min(items.length, most) * rowH + pad
                             : Menus.scope !== "" ? rowH + pad : 0      // "Nothing found"

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
  readonly property bool fullscreen: Fullscreen.on(screen?.name ?? "")
  // no anchors: the compositor centres it
  implicitWidth: cardW + 2 * sideW       // as much room on the left: that keeps the left half in the middle
  implicitHeight: cardH
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: fullscreen ? WlrLayer.Overlay : WlrLayer.Top      // over a fullscreen window too
  WlrLayershell.namespace: "quickshell-search"
  WlrLayershell.keyboardFocus: reveal.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  color: "transparent"
  visible: reveal.alive
  mask: reveal.open ? onCard : nothing
  Region { id: nothing }
  Region { id: onCard; item: place }

  // a click anywhere else closes it (once its window is really there)
  HyprlandFocusGrab {
    active: win.reveal.open && win.backingWindowVisible
    windows: [win]
    onCleared: if (win.reveal.open) Menus.close()
  }

  // ── moving ──
  function top() { current = 0; first = 0; pick = 0 }
  Connections {
    target: Menus
    function onOpened() { input.text = Menus.query; win.numbers = false; win.lastMouse = Qt.point(-1, -1); win.top(); win.go(Menus.start); win.focusIn() }
    function onQueryChanged() { if (input.text !== Menus.query) input.text = Menus.query; win.top() }
  }
  function focusIn() { if (form) lined.to(0); else input.forceActiveFocus() }
  onFormChanged: if (Menus.open) focusIn()
  onItemsChanged: {
    if (current >= items.length) current = Math.max(0, items.length - 1)
    first = Math.max(0, Math.min(first, lines - fits))
  }
  onCurrentChanged: { pick = 0; Menus.confirming = "" }

  function go(to) {
    if (items.length === 0) return
    current = Math.max(0, Math.min(items.length - 1, to))
    const line = grid ? Math.floor(current / cols) : current
    if (line < first) first = line
    else if (line >= first + fits) first = line - fits + 1
  }
  function down(n) {
    if (!grid) { go(current + n); return }
    const row = Math.max(0, Math.min(lines - 1, Math.floor(current / cols) + n))
    go(row * cols + current % cols)
  }
  function scroll(n) { first = Math.max(0, Math.min(lines - fits, first + n)) }

  // Hover selects only when the mouse really moved: rows filled anew under a
  // resting pointer mustn't steal the selection.
  property point lastMouse: Qt.point(-1, -1)
  function hoverAt(i, p) {
    const known = lastMouse.x >= 0
    if (known && Math.abs(p.x - lastMouse.x) < 1 && Math.abs(p.y - lastMouse.y) < 1) return
    lastMouse = p
    if (known && i < items.length) current = i      // the first one only says where it rests
  }

  function choose(i, fresh) {
    const it = items[i]
    if (it) Menus.choose(it.emojis ? it.emojis[i === current ? pick : 0] : it, fresh)
  }

  FirstFrame { reveal: win.reveal }

  // where the card is, whatever size it's drawn at on its way in: takes the clicks
  Item { id: place; x: win.sideW; width: card.width; height: card.height }

  Rectangle {
    id: card
    x: win.sideW
    width: win.cardW + (win.wide ? win.sideW : 0)
    height: win.wide ? win.cardH : win.head + win.bodyH
    opacity: win.reveal.progress
    scale: Theme.grow + (1 - Theme.grow) * win.reveal.progress
    color: Theme.alpha(Theme.bg0, 0.97)
    border.width: 1
    border.color: Theme.bg2
    clip: true

    // under everything: the wheel, and clicks that hit nothing
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      property real acc: 0
      onWheel: w => {
        acc += w.angleDelta.y
        const n = Math.trunc(acc / 120)
        acc -= n * 120
        if (n !== 0) win.scroll(-n * (win.grid ? 1 : 2))
      }
    }

    // ── the line ──
    // which list it is, once what's typed covers the name
    Label {
      id: where
      anchors { right: parent.left; rightMargin: 20 - win.cardW }
      y: Math.round((win.head - height) / 2)
      text: input.text !== "" && Menus.scope !== "" ? Menus.placeholder : ""
      color: Theme.textLow
      font.pixelSize: Theme.textSm
    }
    TextInput {
      id: input
      anchors { left: parent.left; leftMargin: 20; right: where.left; rightMargin: where.text !== "" ? Theme.sp.md : 0 }
      y: Math.round((win.head - height) / 2)
      color: Theme.textHi
      selectionColor: Theme.controlPressed
      selectedTextColor: Theme.textHi
      font.family: Theme.font
      font.pixelSize: 17
      clip: true
      focus: true
      enabled: !win.form                 // it's only the title then
      cursorDelegate: Rectangle { width: Theme.line; color: Menus.scope === "clipboard" ? Menus.hue : Theme.accent; opacity: win.form ? 0 : 1 }
      renderType: Text.NativeRendering
      onTextEdited: Menus.type(text)

      // empty: where you are; else the rest of the selected one's name
      readonly property string rest: {
        const t = win.texts || win.on?.emojis ? "" : win.on?.title ?? ""
        return text !== "" && t.toLowerCase().startsWith(text.toLowerCase()) ? t.slice(text.length) : ""
      }
      Label {
        x: input.text === "" ? (win.form ? 0 : Theme.sp.sm) : input.contentWidth + Theme.line
        text: input.text === "" ? Menus.placeholder : input.rest
        visible: x + 20 < input.width
        width: input.width - x
        color: Theme.textOff
        font.pixelSize: 17
      }

      Timer { id: held; interval: 250; onTriggered: win.numbers = true }
      Keys.onReleased: e => { if (e.key === Qt.Key_Control) { held.stop(); win.numbers = false } }
      Keys.onPressed: e => {
        const k = e.key
        const ctrl = (e.modifiers & Qt.ControlModifier) !== 0
        const again = e.isAutoRepeat
        const atEnd = cursorPosition === text.length && selectedText === ""
        const line = win.grid || !!win.on?.emojis
        e.accepted = true
        if (k === Qt.Key_Control) { if (!again) held.restart(); e.accepted = false }
        else if (k === Qt.Key_Escape) { if (again) return; if (Menus.query !== "") Menus.query = ""; else Menus.close() }
        // (held down it does nothing more: it could say yes to a shutdown)
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) { if (!again) win.choose(win.current, ctrl) }
        else if (ctrl && k >= Qt.Key_1 && k <= Qt.Key_9) { if (!again && !win.grid && k - Qt.Key_1 < win.most) { const i = win.first + k - Qt.Key_1; if (win.items[i]) { win.current = i; win.choose(i, false) } } }
        else if (k === Qt.Key_Down || (ctrl && (k === Qt.Key_J || k === Qt.Key_N))) win.down(1)
        else if (k === Qt.Key_Up || (ctrl && (k === Qt.Key_K || k === Qt.Key_P))) win.down(-1)
        else if (k === Qt.Key_PageDown) win.down(win.fits - 1)
        else if (k === Qt.Key_PageUp) win.down(1 - win.fits)
        else if (ctrl && (k === Qt.Key_D || k === Qt.Key_U) && preview.shown) preview.scroll(k === Qt.Key_D ? 1 : -1)
        else if (k === Qt.Key_Tab) { if (!again) Menus.narrow(win.on) }
        else if (k === Qt.Key_Backtab) { if (!again) Menus.back() }
        // holding it down empties the line, but doesn't leave the scope
        else if (k === Qt.Key_Backspace && text === "" && Menus.scope !== "") { if (!again) Menus.back() }
        else if (line && k === Qt.Key_Right) { if (win.grid) win.go(win.current + 1); else win.pick = Math.min(win.on.emojis.length - 1, win.pick + 1) }
        else if (line && k === Qt.Key_Left && !(win.grid && win.current === 0 && text === "")) { if (win.grid) win.go(win.current - 1); else win.pick = Math.max(0, win.pick - 1) }
        else if (k === Qt.Key_Left && text === "" && Menus.scope !== "") { if (!again) Menus.back() }
        else if (k === Qt.Key_Right && atEnd && text !== "" && rest !== "") Menus.query = win.on.title
        else if (k === Qt.Key_Right && atEnd && win.on?.door) { if (!again) win.choose(win.current, false) }
        else if (ctrl && k === Qt.Key_T && Menus.scope === "clipboard") { if (!again && win.on?.keep) win.on.keep() }
        // inside the text it still deletes letters
        else if (k === Qt.Key_Delete && atEnd && (Menus.scope === "templates" || Menus.scope === "timer")) { if (!again && win.on?.remove) win.on.remove() }
        else if ((k === Qt.Key_Plus || k === Qt.Key_Equal) && text === "" && Menus.scope === "timer" && win.on?.more) win.on.more()
        else e.accepted = false
      }
    }

    // ── the results ──
    Item {
      visible: !win.grid && !win.form
      x: win.pad
      y: win.head
      width: win.listW
      height: win.bodyH
      Repeater {
        model: win.most
        SearchRow {
          required property int index
          readonly property int at: win.first + index
          y: index * win.rowH
          width: win.listW
          height: win.rowH
          small: win.texts
          pictured: win.pictured
          item: win.grid || index >= win.most ? null : win.items[at] ?? null
          selected: at === win.current
          pick: win.pick
          number: win.numbers && index < 9 ? index + 1 : 0
          onHovered: p => win.hoverAt(at, p)
          onPicked: i => { if (selected) win.pick = i }
          onChosen: fresh => { win.current = at; win.choose(at, fresh) }
        }
      }
      Label {
        visible: win.items.length === 0 && Menus.scope !== ""
        x: Theme.sp.md
        height: win.rowH
        verticalAlignment: Text.AlignVCenter
        text: Menus.scope === "files" && Menus.query.trim().length < 4 ? "No file of yours so far: keep typing"
            : Menus.scope === "timer" ? "A time first: 10, 1:30, 20 pasta"
            : Menus.query !== "" ? "Nothing found"
            : Menus.scope === "wallpaper" ? "Put pictures in ~/Pictures/Wallpapers"
            : Menus.scope === "templates" ? "None yet: Ctrl + T on a text in the clipboard" : "Nothing here"
        width: win.listW - 2 * Theme.sp.md
        color: Theme.textLow
      }
    }

    // a contest: what it comes to is worked out in Menus.qml (contest)
    Column {
      id: lined
      visible: win.form
      x: win.pad
      y: win.head
      width: win.listW
      property int line: 0
      readonly property var contest: Menus.contest
      // the three lines, "Start now", then the planned ones
      readonly property int count: 4 + (contest.old ? 0 : Chrono.contestPlans.length)
      onCountChanged: if (win.form && line >= count) to(0)
      function to(i) {
        line = (i + count) % count
        if (line < 3) fields.itemAt(line)?.focusIn()
        else if (line === 3) start.forceActiveFocus()
        else plans.itemAt(line - 4)?.forceActiveFocus()
      }
      function change(p) { contest.change(p); if (contest.old) to(0) }
      function leave() { contest.reset(); to(0) }
      function key(e, field) {
        const k = e.key, ctrl = (e.modifiers & Qt.ControlModifier) !== 0, again = e.isAutoRepeat
        const whole = !!field && field.whole
        e.accepted = true
        if (k === Qt.Key_Escape) { if (again) return; if (contest.asking) Menus.confirming = ""; else if (contest.old) leave(); else Menus.close() }
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) { if (again) return; if (field) to(line + 1); else if (line > 3) change(Chrono.contestPlans[line - 4]); else contest.go() }
        else if (k === Qt.Key_Down || k === Qt.Key_Tab || (ctrl && (k === Qt.Key_J || k === Qt.Key_N))) to(line + 1)
        else if (k === Qt.Key_Up || k === Qt.Key_Backtab || (ctrl && (k === Qt.Key_K || k === Qt.Key_P))) to(line - 1)
        else if (line === 0 && (k === Qt.Key_Backspace || k === Qt.Key_Left) && field.text === "") { if (again) return; if (contest.old) leave(); else Menus.back() }
        else if (whole && (k === Qt.Key_Left || k === Qt.Key_Right)) field.step(k === Qt.Key_Left ? -1 : 1)
        else e.accepted = false
      }
      Timer {
        running: win.form && win.reveal.open && !lined.contest.asking
        interval: 5000
        repeat: true
        onTriggered: lined.contest.now = Date.now()
      }

      // its name, what's typed, what that comes to, and below it the usual
      // values. Going to one selects all of it, so typing replaces it.
      Repeater {
        id: fields
        model: 3
        Item {
          id: one
          required property int index
          readonly property var contest: lined.contest
          readonly property string key: ["from", "length", "place"][index]
          readonly property string value: contest[key]
          readonly property bool ok: [contest.fromOk, contest.lengthOk, contest.placeOk][index]
          readonly property string note: !ok ? ""
            : index === 0 ? (contest.at === 0 ? "right away" : "in " + Chrono.words(Math.ceil((contest.at - contest.now) / 60000) * 60000))
            : index === 1 ? (contest.fromOk ? "until " + contest.until : "")
            : contest.site !== contest.place.trim() ? contest.site : ""
          readonly property var picks: [contest.froms, contest.lengths, contest.places][index]      // [as shown, as typed]
          readonly property bool on: field.activeFocus
          readonly property string text: field.text
          readonly property bool whole: field.text === "" || field.selectedText === field.text
          function focusIn() { field.forceActiveFocus(); field.selectAll() }
          // "atc" is AtCoder too, "120" is 2 h
          function same(v) { return index === 0 ? v === value : index === 1 ? Chrono.contestTime(v) === contest.min : Chrono.contestSite(v) === contest.site }
          function step(n) {
            const i = picks.findIndex(p => same(p[1]))
            pick(i < 0 ? 0 : Math.max(0, Math.min(picks.length - 1, i + n)))
          }
          function pick(i) { contest[key] = picks[i][1]; focusIn() }
          onValueChanged: if (field.text !== value) field.text = value

          width: lined.width
          height: 74
          Rectangle { width: parent.width; height: 40; color: one.on ? Theme.bg1 : Theme.alpha(Theme.bg1, 0) }
          MouseArea { width: parent.width; height: 40; cursorShape: Qt.IBeamCursor; onClicked: { lined.line = one.index; one.focusIn() } }
          Label {
            x: Theme.sp.md
            height: 40
            verticalAlignment: Text.AlignVCenter
            text: ["Starts", "Length", "Site"][one.index]
            color: one.on ? Theme.textMid : Theme.textLow
          }
          TextInput {
            id: field
            x: 84
            width: parent.width - x - said.width - 2 * Theme.sp.md
            height: 40
            verticalAlignment: TextInput.AlignVCenter
            maximumLength: 100
            color: one.ok ? Theme.textHi : Theme.crit
            selectionColor: Theme.controlPressed
            selectedTextColor: color
            font.family: Theme.font
            font.pixelSize: 15
            clip: true
            selectByMouse: true
            renderType: Text.NativeRendering
            onTextEdited: lined.contest[one.key] = text
            onActiveFocusChanged: if (activeFocus) lined.line = one.index; else deselect()
            Keys.onPressed: e => lined.key(e, one)
            Label {
              visible: field.text === ""
              height: parent.height
              verticalAlignment: Text.AlignVCenter
              text: ["now", "2h 30m", "a judge, or an address"][one.index]
              color: one.on ? Theme.textMid : Theme.textBody
              font.pixelSize: 15
            }
          }
          Label {
            id: said
            anchors { right: parent.right; rightMargin: Theme.sp.md }
            height: 40
            verticalAlignment: Text.AlignVCenter
            text: one.note
            color: Theme.textLow
            font.pixelSize: Theme.textSm
          }
          Row {
            x: 84 - Theme.sp.sm
            y: 42
            spacing: Theme.sp.xs
            Repeater {
              model: one.picks
              Button {
                required property var modelData
                required property int index
                text: modelData[0]
                on: one.same(modelData[1])
                hue: Theme.hue.contest
                ghost: true
                bold: false
                size: Theme.ctl.sm
                padding: Theme.sp.sm
                onClicked: one.pick(index)
              }
            }
          }
        }
      }

      // the last line: starts it
      MouseArea {
        id: start
        width: parent.width
        height: 56
        hoverEnabled: true
        readonly property bool on: lined.line === 3
        readonly property bool asking: lined.contest.asking
        onClicked: { lined.to(3); lined.contest.go() }
        Keys.onPressed: e => lined.key(e, null)
        Rectangle {
          anchors.fill: parent
          color: start.asking ? Theme.alpha(Theme.crit, 0.18) : start.pressed ? Theme.bg2 : start.on || start.containsMouse ? Theme.bg1 : Theme.alpha(Theme.bg1, 0.4)
        }
        Column {
          x: Theme.sp.md
          width: parent.width - x - Theme.sp.md
          anchors.verticalCenter: parent.verticalCenter
          spacing: Theme.sp.xxs
          Label {
            width: parent.width
            text: start.asking ? (lined.contest.at > 0 ? "No way out once it starts. Enter again" : "No way out of it. Enter again")
                : lined.contest.at === 0 ? "Start now" : lined.contest.old ? "Change it" : "Plan it"
            color: start.asking ? Theme.crit : !lined.contest.ready ? Theme.textOff : start.on ? Theme.textHi : Theme.textBody
            font.pixelSize: 15
          }
          Label {
            width: parent.width
            text: lined.contest.problem || (lined.contest.looking ? "looking at " + lined.contest.site + " …" : lined.contest.summary)
            color: lined.contest.problem !== "" ? Theme.crit : start.on ? Theme.textMid : Theme.textLow
            font.pixelSize: Theme.textSm
            wrapMode: Text.Wrap
            maximumLineCount: 2
          }
        }
      }

      // what's planned already; while one is being changed: how it was
      Repeater {
        id: plans
        model: !win.form ? [] : lined.contest.old ? [lined.contest.old] : Chrono.contestPlans
        MouseArea {
          id: plan
          required property var modelData
          required property int index
          readonly property bool old: lined.contest.old !== null
          width: lined.width
          height: 28
          enabled: !old
          hoverEnabled: true
          onActiveFocusChanged: if (activeFocus) lined.line = 4 + index
          onClicked: lined.change(modelData)
          Keys.onPressed: e => lined.key(e, null)
          Rectangle { anchors.fill: parent; color: plan.activeFocus || plan.containsMouse ? Theme.bg1 : Theme.alpha(Theme.bg1, 0) }
          Label {
            x: Theme.sp.md
            anchors.verticalCenter: parent.verticalCenter
            text: plan.old ? "Was" : "Planned"
            color: Theme.textLow
            font.pixelSize: Theme.textSm
          }
          Label {
            x: 84
            width: parent.width - x - hint.width - 2 * Theme.sp.md
            anchors.verticalCenter: parent.verticalCenter
            text: Chrono.contestSpan(plan.modelData.at, plan.modelData.min, lined.contest.now) + " on " + plan.modelData.site
            color: plan.old ? Theme.textMid : Menus.hue
            font.pixelSize: Theme.textSm
          }
          Label {
            id: hint
            anchors { right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
            text: plan.old ? "" : plan.modelData.at <= lined.contest.now ? "starting" : plan.activeFocus || plan.containsMouse ? "change" : ""
            color: Theme.textMid
            font.pixelSize: Theme.textSm
          }
        }
      }
    }

    // emoji
    Grid {
      visible: win.grid
      x: win.pad
      y: win.head
      columns: win.cols
      Repeater {
        model: win.grid ? win.cols * win.gridRows : 0
        EmojiCell {
          required property int index
          readonly property int at: win.first * win.cols + index
          width: win.cell
          height: win.cell
          glyph: win.items[at]?.icon ?? ""
          selected: at === win.current && glyph !== ""
          onHovered: p => win.hoverAt(at, p)
          onChosen: { win.current = at; win.choose(at, false) }
        }
      }
    }

    // ── the right half ──
    Rectangle {
      visible: win.wide
      x: win.cardW
      y: 1
      width: win.sideW - 1               // inside the card's edge
      height: parent.height - 2
      color: Theme.well
    }
    PreviewPart {
      id: preview
      x: win.cardW
      y: 1
      width: win.sideW - 1
      height: parent.height - 2
      steady: win.viewing
      item: !Menus.open && !win.reveal.alive ? null : win.on
      hints: !item ? [] : Menus.scope === "wallpaper" ? [["Enter", "use it"], ["Ctrl Enter", "and stay here"]]
           : item.path ? [["Enter", "open"], ["Ctrl Enter", "its folder"]]
           : item.keep ? [["Enter", "copy"], ["Ctrl T", "keep as a template"]]
           : Menus.scope === "templates" ? [["Enter", "copy"], ["Del", "delete"]] : [["Enter", "copy"]]
    }
  }
}
