// Menu.qml — the menu's window (what is in it: Menus.qml). One frame for every
// section: the search on top, the keys at the bottom, and between them one of
// five shapes (Menus.shape). It drops down from behind the bar under the
// clock (DropPanel.qml):
//
//   home    just opened: the apps you use most, then the open windows. Only
//           as tall as it needs to be
//   list    what a search finds, and files (MenuLine.qml)
//   grid    apps (AppCell.qml) and emoji
//   split   clipboard and templates: a list, and the selected one in full
//           beside it (MenuPreview.qml)
//   keys    keybinds: groups in two columns
//
// Each section has its own colour (Menus.hue): its name, the line under the
// search and the highlight. One highlight glides to the selected one; the view
// scrolls after it. While a key is held down both jump instead: the repeats
// come faster than a glide takes, and it would trail behind.
//
//   type          search            Enter / click   choose
//   ↑ ↓  Tab      move              Ctrl + Enter    an app: a new window; a file: its folder
//   Ctrl + J / K  move              Esc             close
//   PgUp / PgDn   move a page       click outside   close
//   ← →           move (apps, emoji, keybinds)
//   Backspace     on an empty search: from a section back to everything
//   Ctrl + T      clipboard: move the selected text to templates
//   Del           templates: delete the selected one; apps: hide it, or bring
//                 a hidden one back (at the end of the search)

import QtQuick
import Quickshell

DropPanel {
  id: win

  name: "menu"
  centered: true
  exclusive: true
  cardWidth: 680
  cardHeight: head + foot + (shape === "home" ? homeHeight : bodyHeight)
  maxHeight: head + foot + bodyHeight
  animateHeight: true
  onDismissed: Menus.close()

  readonly property string shape: Menus.shape
  readonly property bool emoji: Menus.mode === "emoji"
  readonly property color hue: Menus.hue
  readonly property var items: shape === "keys" ? keys.items : Menus.items
  property int current: 0
  property bool still: true          // the highlight jumps (a new list) instead of gliding

  // ── sizes ──
  readonly property int head: 48                      // the search field and its line
  readonly property int pad: Theme.sp.md
  readonly property int foot: 34                      // the keys at the bottom
  readonly property int bodyHeight: splitRows * step - Theme.sp.xxs + 2 * pad
  readonly property int inner: cardWidth - 2 * pad
  // split
  readonly property int splitRows: 10
  readonly property int rowH: 32
  readonly property int step: rowH + Theme.sp.xxs
  readonly property int listW: 248
  // list
  readonly property int lineH: 34
  readonly property int lineStep: lineH + Theme.sp.xxs
  // grid
  readonly property int cols: emoji ? 15 : 6
  readonly property int cellW: emoji ? 42 : 109
  readonly property int cellH: emoji ? 42 : 94
  readonly property int gridHeight: bodyHeight - 2 * pad
  // home: a row of apps, a heading, the windows
  readonly property int homeApps: shape === "home" ? Math.min(Menus.homeApps, Menus.apps.length) : 0
  readonly property int homeHead: 32
  readonly property int homeTop: cellH + homeHead
  readonly property int homeFull: 2 * pad + (items.length > homeApps ? homeTop + (items.length - homeApps) * lineH : cellH)
  readonly property int homeHeight: Math.min(bodyHeight, homeFull)
  // emoji: the recent ones, apart above the others
  readonly property int recent: emoji && Menus.query.trim() === "" ? Math.min(Menus.recentEmoji, items.length) : 0
  readonly property int recentRows: rowsIn(recent)
  readonly property int recentGap: recent > 0 ? Theme.sp.lg : 0
  readonly property int recentHeight: recentRows * cellH + recentGap
  function rowsIn(n) { return Math.ceil(n / cols) }
  // keys
  readonly property int keyW: 318
  readonly property int keyH: 26
  readonly property int keyHead: 26

  // ── where things are ──
  // keybinds: each group under its heading, in its column; while searching in
  // the shorter one, so what's left stays together
  readonly property var keys: {
    const out = { items: [], places: [], heads: [], height: 0 }
    if (shape !== "keys") return out
    const groups = []
    for (const it of Menus.items) {
      if (!it.group) return out        // still the menu before this one's
      let g = groups.find(g => g.name === it.group)
      if (!g) { g = { name: it.group, mods: it.mods, col: it.col, items: [] }; groups.push(g) }
      g.items.push(it)
    }
    const y = [pad, pad]
    const cells = [[], []]
    const searching = Menus.query.trim() !== ""
    for (const g of groups) {
      const c = searching ? (y[1] < y[0] ? 1 : 0) : g.col
      const x = pad + c * (inner - keyW)
      out.heads.push({ name: g.name, mods: g.mods, x: x, y: y[c] })
      y[c] += keyHead
      g.items.forEach((it, i) => {
        cells[c].push({ it: it, place: { x: x, y: y[c], w: keyW, h: keyH, lead: i === 0 ? keyHead + pad : 0 } })
        y[c] += keyH
      })
      y[c] += Theme.sp.lg
    }
    for (const cell of cells[0].concat(cells[1])) { out.items.push(cell.it); out.places.push(cell.place) }
    out.height = Math.max(y[0], y[1]) + pad - Theme.sp.lg
    return out
  }

  function rowOf(i) { return i < recent ? Math.floor(i / cols) : recentRows + Math.floor((i - recent) / cols) }
  function colOf(i) { return (i < recent ? i : i - recent) % cols }

  // item i inside its view; `lead`: what to show above it (its heading)
  function place(i) {
    if (shape === "keys") return keys.places[i] ?? { x: 0, y: 0, w: 0, h: 0, lead: 0 }
    if (shape === "split") return { x: 0, y: i * step, w: listW, h: rowH, lead: 0 }
    if (shape === "list") return { x: 0, y: i * lineStep, w: inner, h: lineH, lead: 0 }
    if (shape === "home") return i < homeApps ? { x: i * cellW, y: pad, w: cellW, h: cellH, lead: pad }
                                              : { x: 0, y: pad + homeTop + (i - homeApps) * lineH, w: inner, h: lineH,
                                                  lead: i === homeApps ? homeTop + pad : 0 }
    // (the recent emoji are the grid's header: it ends at 0)
    const r = rowOf(i)
    return { x: colOf(i) * cellW, y: r < recentRows ? r * cellH - recentHeight : (r - recentRows) * cellH,
             w: cellW, h: cellH, lead: 0 }
  }
  readonly property Flickable view: shape === "keys" ? keysView : shape === "split" ? listView
                                  : shape === "grid" ? gridView : shape === "home" ? homeView : lineView
  readonly property int viewTop: shape === "grid" ? -recentHeight : 0

  // Selection back to the top when the list changes.
  onItemsChanged: if (current >= items.length) current = Math.max(0, items.length - 1)
  Connections {
    target: Menus
    function onQueryChanged() { win.top() }
    function onOpened() { input.text = ""; listView.rebuild(); gridView.rebuild(); lineView.rebuild(); win.top(); input.forceActiveFocus() }
  }
  function top() {
    still = true
    current = 0
    pick = 0
    scroll.stop()
    homeView.contentY = 0
    lineView.contentY = 0
    view.contentY = viewTop
    still = false
  }
  Component.onCompleted: { top() }

  // several emoji on one line of a search: ← → goes along them
  property int pick: 0
  onCurrentChanged: { pick = 0; Menus.confirming = "" }
  readonly property var on: items[current] ?? null

  // the preview follows the selection
  readonly property var picked: shape === "split" ? items[current] ?? null : null
  onPickedChanged: Menus.picked = picked

  // d items on; dy rows (in a grid: the same column)
  function go(to, held) {
    if (items.length === 0) return
    still = held
    current = Math.max(0, Math.min(items.length - 1, to))
    show(held)
    still = false
  }
  function moveRow(dy, held) {
    // from the apps down to the first window, and back up
    if (shape === "home" && current < homeApps) { if (dy > 0 && items.length > homeApps) go(homeApps, held); return }
    if (shape !== "grid") { go(shape === "home" && dy < -1 ? Math.max(homeApps, current + dy) : current + dy, held); return }
    const row = Math.max(0, Math.min(recentRows + rowsIn(items.length - recent) - 1, rowOf(current) + dy))
    const col = colOf(current)
    go(row < recentRows ? Math.min(row * cols + col, recent - 1)
                        : recent + (row - recentRows) * cols + col, held)
  }
  // ← →: the next one; in the keybinds the other column, at the same height
  function moveSide(d, held) {
    if (shape === "grid") { go(current + d, held); return }
    if (shape === "home") { go(Math.max(0, Math.min(homeApps - 1, current + d)), held); return }
    if (shape === "list") { pick = Math.max(0, Math.min(on.emojis.length - 1, pick + d)); return }
    const from = place(current)
    let best = -1
    keys.places.forEach((p, i) => {
      if (Math.sign(p.x - from.x) !== d) return
      if (best < 0 || Math.abs(p.y - from.y) < Math.abs(keys.places[best].y - from.y)) best = i
    })
    if (best >= 0) go(best, held)
  }

  // bring the selected one into view
  function show(jump) {
    const v = view
    const p = place(current)
    const from = scroll.running && scroll.target === v ? scroll.to : v.contentY
    const above = p.y - p.lead
    const below = p.y + p.h + (shape === "keys" || shape === "home" ? pad : 0)
    const to = above < from ? above : below > from + v.height ? below - v.height : from
    v.cancelFlick()
    if (jump) { scroll.stop(); v.contentY = to; return }
    if (to === from) return
    scroll.stop()
    scroll.target = v
    scroll.to = to
    scroll.start()
  }
  Anim { id: scroll; property: "contentY"; kind: "hover" }

  // Hover selects only when the mouse really moved: rows redrawn under a
  // resting pointer (a toggle flipping, the list changing) mustn't steal the
  // selection.
  property point lastMouse: Qt.point(-1, -1)
  function hoverAt(i, p) {
    const first = lastMouse.x < 0
    // (a whole pixel: mapping through a scrolling list rounds a little)
    const moved = Math.abs(p.x - lastMouse.x) >= 1 || Math.abs(p.y - lastMouse.y) >= 1
    if (!first && !moved) return
    lastMouse = p
    if (!first) current = i   // the first event only says where it rests
  }

  // the selected one's second action (Ctrl + T / Del)
  function action(i) {
    const a = items[i]?.action
    if (a && Menus.open) a.run()
  }

  // fresh: an app that's open already gets a new window
  function choose(i, fresh) {
    const it = items[i]
    if (!it || !Menus.open) return
    const what = it.emojis ? it.emojis[pick] ?? it.emojis[0] : it
    if (!(fresh && what.fresh ? what.fresh() : what.act())) Menus.close()
  }

  // what the keys do right now, for the bottom line
  readonly property bool isOpen: !!on?.entry && Menus.windowOf(on.entry) !== null
  readonly property var hints: {
    const l = []
    if (!on) return l
    const enter = () => win.choose(win.current, false)
    if (Menus.confirming !== "" && Menus.confirming === on.key) return [{ keys: ["Enter"], text: on.verb, run: enter }]
    if (Menus.mode === "keybinds") { if (on.run) l.push({ keys: ["Enter"], text: "do it", run: enter }) }
    else l.push({ keys: on.section ? ["Enter", "Tab"] : ["Enter"], run: enter,
                  text: isOpen ? "go to it" : on.entry ? "open" : on.verb ?? "copy" })
    if (on.freshly) l.push({ keys: ["Ctrl", "Enter"], text: on.freshly, run: () => win.choose(win.current, true) })
    if (isOpen) l.push({ keys: ["Ctrl", "Enter"], text: "new window", run: () => win.choose(win.current, true) })
    if (on.action && Menus.mode !== "all") l.push({ keys: on.action.keys, text: on.action.label, run: () => win.action(win.current) })
    return l
  }

  // ── search ──
  Item {
    id: search
    width: win.cardWidth
    height: win.head

    Icon {
      id: modeIcon
      x: Theme.sp.lg
      y: Math.round((win.head - Theme.line - height) / 2)
      glyph: Menus.modeIcon
      size: Theme.iconSm
      color: win.hue
      animateColor: false
    }

    // the section you're in
    Rectangle {
      id: tag
      visible: Menus.title !== ""
      anchors { left: modeIcon.right; leftMargin: visible ? Theme.sp.md : 0; verticalCenter: modeIcon.verticalCenter }
      width: visible ? tagText.implicitWidth + 2 * Theme.sp.sm : 0
      height: Theme.ctl.sm
      radius: Theme.radiusSm
      color: Theme.alpha(win.hue, 0.2)
      Label {
        id: tagText
        anchors.centerIn: parent
        text: Menus.title
        color: win.hue
        font.pixelSize: Theme.fontSize
        font.bold: true
      }
    }

    TextInput {
      id: input
      anchors { left: tag.right; leftMargin: Theme.sp.md; right: count.left; rightMargin: Theme.sp.md }
      anchors.verticalCenter: modeIcon.verticalCenter
      color: Theme.textHi
      selectionColor: Theme.controlPressed
      selectedTextColor: Theme.textHi
      font.family: Theme.font
      font.pixelSize: Theme.textLg
      clip: true
      focus: true
      cursorDelegate: Rectangle { width: Theme.line; color: win.hue }
      renderType: Text.NativeRendering
      onTextChanged: if (Menus.open) Menus.query = text
      Component.onCompleted: forceActiveFocus()

      Label {
        visible: input.text === ""
        x: Theme.sp.xs
        text: Menus.title === "" ? "Search anything" : "Search " + Menus.title.toLowerCase()
        color: Theme.textOff
        font.pixelSize: Theme.textLg
      }

      Keys.onPressed: e => {
        const ctrl = e.modifiers & Qt.ControlModifier
        const held = e.isAutoRepeat
        const all = Menus.mode === "all"
        const side = win.shape === "grid" || win.shape === "keys" || (win.shape === "home" && win.current < win.homeApps)
                     || (win.shape === "list" && !!win.on?.emojis)
        // Tab: the next app, not the next row
        const tab = Menus.mode === "apps" || win.shape === "home"
        const app = Menus.mode === "apps" || (all && !!win.on?.entry)
        const page = win.shape === "grid" ? Math.floor(win.gridHeight / win.cellH) - 1 : win.shape === "split" ? win.splitRows : 9
        if (e.key === Qt.Key_Escape) Menus.close()
        else if (ctrl && e.key === Qt.Key_T && Menus.mode === "clipboard") { if (!held) win.action(win.current) }
        // Del inside the search text still deletes letters; holding it down
        // doesn't go through the list
        else if (e.key === Qt.Key_Delete && (Menus.mode === "templates" || app)
                 && input.cursorPosition === input.text.length && input.selectedText === "") { if (!held) win.action(win.current) }
        // (held down it does nothing more: it could say yes to a shutdown)
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (!held) win.choose(win.current, !!ctrl) }
        // holding it down empties the search, but doesn't leave the section
        else if (e.key === Qt.Key_Backspace && input.text === "" && !all) { if (!held) Menus.enter("all") }
        else if (e.key === Qt.Key_Tab && win.on?.section) { if (!held) win.choose(win.current, false) }
        else if (e.key === Qt.Key_Tab && tab) win.go(win.current + 1, held)
        else if (e.key === Qt.Key_Backtab && tab) win.go(win.current - 1, held)
        else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab || (ctrl && (e.key === Qt.Key_J || e.key === Qt.Key_N))) win.moveRow(1, held)
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || (ctrl && (e.key === Qt.Key_K || e.key === Qt.Key_P))) win.moveRow(-1, held)
        else if (e.key === Qt.Key_PageDown) win.moveRow(page, held)
        else if (e.key === Qt.Key_PageUp) win.moveRow(-page, held)
        else if (side && e.key === Qt.Key_Right) win.moveSide(1, held)
        else if (side && e.key === Qt.Key_Left) win.moveSide(-1, held)
        else return
        e.accepted = true
      }
    }

    Label {
      id: count
      anchors { right: parent.right; rightMargin: Theme.sp.lg; verticalCenter: modeIcon.verticalCenter }
      visible: Menus.mode !== "all"
      text: Menus.query !== "" ? win.items.length + (Menus.mode === "files" && win.items.length === 100 ? "+" : "") : "Backspace: everything"
      color: Menus.query !== "" ? Theme.textLow : Theme.textOff
      font.pixelSize: Theme.textSm
      MouseArea {
        anchors.fill: parent
        enabled: Menus.query === ""
        cursorShape: Qt.PointingHandCursor
        onClicked: Menus.enter("all")
      }
    }
  }
  Rectangle {
    x: Theme.line
    y: win.head - height
    width: win.cardWidth - 2 * Theme.line
    height: Theme.line
    color: Theme.alpha(win.hue, 0.55)
  }

  // ── between the search and the keys ───────────────────────────────────────
  Item {
    id: body
    y: win.head
    width: win.cardWidth
    height: parent.height - win.head - win.foot
    clip: true

    // ── the highlight, under the rows ──
    // Behind the list and following its scrolling, not inside it: in there it
    // stopped being drawn once the list had scrolled.
    Item {
      id: marks
      visible: win.items.length > 0
      x: win.view.x
      y: win.view.y
      width: win.view.width
      height: win.view.height
      clip: true

      Rectangle {
        readonly property var at: win.place(win.current)
        readonly property int inset: win.shape === "grid" || (win.shape === "home" && win.current < win.homeApps) ? Theme.sp.xxs : 0
        // its place in the list; what glides
        property real atX: at.x
        property real atY: at.y
        Behavior on atX { enabled: !win.still; Anim { kind: "hover" } }
        Behavior on atY { enabled: !win.still; Anim { kind: "hover" } }
        x: atX + inset
        y: atY - win.view.contentY + inset
        width: at.w - 2 * inset
        height: at.h - 2 * inset
        radius: Theme.radius
        color: Theme.alpha(Menus.mode === "all" ? Menus.hueOf(win.on) : win.hue, 0.2)
      }
    }

    // ── split: the list, the preview ──
    ListView {
      id: listView
      visible: win.shape === "split"
      x: win.pad
      y: win.pad
      width: win.listW
      height: win.splitRows * win.step - Theme.sp.xxs
      clip: true
      spacing: Theme.sp.xxs
      // A new model puts the list back at the top. When it's only read again
      // (clipboard, templates) it has to stay where it was, or the selected row
      // is left out of sight. (A search goes to the top: top().)
      readonly property var rows: win.shape === "split" ? win.items : []
      // another menu's rows: lay them out afresh, or the first row doesn't end
      // up at 0, where the highlight expects it
      function rebuild() { model = []; model = rows }
      onRowsChanged: {
        const y = contentY
        model = rows
        contentY = Math.max(0, Math.min(y, (rows.length - win.splitRows) * win.step))
      }
      boundsBehavior: Flickable.StopAtBounds
      onMovementStarted: scroll.stop()
      // rows are reused while you type, not built again on every key
      reuseItems: true

      delegate: MenuRow {
        required property var modelData
        required property int index
        width: listView.width
        height: win.rowH
        item: modelData
        selected: index === win.current
        onHovered: p => win.hoverAt(index, p)
        onChosen: win.choose(index, false)
      }
    }
    MenuPreview {
      visible: win.shape === "split" && win.items.length > 0
      x: win.listW + 2 * win.pad
      width: win.cardWidth - x - Theme.line
      height: win.bodyHeight
    }

    // ── grid: apps, emoji ──
    Component {
      id: appCell
      AppCell {
        required property var modelData
        required property int index
        width: win.cellW
        height: win.cellH
        item: modelData
        selected: index === win.current
        onHovered: p => win.hoverAt(index, p)
        onChosen: fresh => win.choose(index, fresh)
      }
    }
    Component {
      id: emojiCell
      EmojiCell {
        required property var modelData
        required property int index
        readonly property int at: win.recent + index
        width: win.cellW
        height: win.cellH
        glyph: modelData.icon ?? ""
        onHovered: p => win.hoverAt(at, p)
        onChosen: win.choose(at, false)
      }
    }

    GridView {
      id: gridView
      visible: win.shape === "grid" && win.items.length > 0
      x: Math.round((win.cardWidth - width) / 2)
      y: win.pad
      width: win.cols * win.cellW
      height: win.gridHeight
      clip: true
      cellWidth: win.cellW
      cellHeight: win.cellH
      delegate: win.emoji ? emojiCell : appCell
      // (as the list: it stays where it was when the model is only read again)
      readonly property var cells: win.shape !== "grid" ? [] : win.recent > 0 ? win.items.slice(win.recent) : win.items
      function rebuild() { model = []; model = cells }
      onCellsChanged: {
        const y = contentY
        model = cells
        forceLayout()
        contentY = Math.max(win.viewTop, Math.min(y, win.rowsIn(cells.length) * win.cellH - height))
      }
      boundsBehavior: Flickable.StopAtBounds
      onMovementStarted: scroll.stop()

      header: Item {
        width: gridView.width
        height: win.recentHeight
        visible: height > 0
        Grid {
          columns: win.cols
          Repeater {
            model: win.recent > 0 ? win.items.slice(0, win.recent) : []
            EmojiCell {
              required property var modelData
              required property int index
              width: win.cellW
              height: win.cellH
              glyph: modelData.icon ?? ""
              onHovered: p => win.hoverAt(index, p)
              onChosen: win.choose(index, false)
            }
          }
        }
        Rectangle {
          x: Theme.sp.sm
          y: win.recentRows * win.cellH + (win.recentGap - height) / 2
          width: parent.width - 2 * x
          height: Theme.line
          color: Theme.control
        }
      }
    }

    // ── list: what a search finds ──
    ListView {
      id: lineView
      visible: win.shape === "list"
      x: win.pad
      y: win.pad
      width: win.inner
      height: win.bodyHeight - 2 * win.pad
      clip: true
      spacing: Theme.sp.xxs
      readonly property var rows: win.shape === "list" ? win.items : []
      function rebuild() { model = []; model = rows }
      onRowsChanged: {
        const y = contentY
        model = rows
        contentY = Math.max(0, Math.min(y, rows.length * win.lineStep - Theme.sp.xxs - height))
      }
      boundsBehavior: Flickable.StopAtBounds
      onMovementStarted: scroll.stop()
      reuseItems: true
      delegate: MenuLine {
        required property var modelData
        required property int index
        width: lineView.width
        height: win.lineH
        item: modelData
        selected: index === win.current
        pick: win.pick
        onHovered: p => win.hoverAt(index, p)
        onPicked: i => { if (selected) win.pick = i }
        onChosen: fresh => win.choose(index, fresh)
      }
    }

    // ── home: the apps you use most, the open windows ──
    Flickable {
      id: homeView
      visible: win.shape === "home"
      x: win.pad
      width: win.inner
      height: win.homeHeight
      contentHeight: win.homeFull
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      onMovementStarted: scroll.stop()

      Repeater {
        model: win.shape === "home" ? win.items.slice(0, win.homeApps) : []
        AppCell {
          required property var modelData
          required property int index
          x: index * win.cellW
          y: win.pad
          width: win.cellW
          height: win.cellH
          item: modelData
          selected: index === win.current
          onHovered: p => win.hoverAt(index, p)
          onChosen: fresh => win.choose(index, fresh)
        }
      }
      Label {
        visible: win.items.length > win.homeApps
        x: Theme.sp.md
        y: win.pad + win.cellH + Theme.sp.sm
        text: "Open now"
        color: Theme.textLow
        font.pixelSize: Theme.textSm
        font.bold: true
      }
      Repeater {
        model: win.shape === "home" ? win.items.slice(win.homeApps) : []
        MenuLine {
          required property var modelData
          required property int index
          readonly property int at: win.homeApps + index
          y: win.pad + win.homeTop + index * win.lineH
          width: win.inner
          height: win.lineH
          item: modelData
          selected: at === win.current
          onHovered: p => win.hoverAt(at, p)
          onChosen: fresh => win.choose(at, fresh)
        }
      }
    }

    // ── keys: the keybinds in their groups ──
    Flickable {
      id: keysView
      visible: win.shape === "keys"
      width: win.cardWidth
      height: win.bodyHeight
      contentHeight: win.keys.height
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      onMovementStarted: scroll.stop()

      Repeater {
        model: win.keys.heads
        Item {
          required property var modelData
          x: modelData.x
          y: modelData.y
          width: win.keyW
          height: win.keyHead
          Label {
            x: Theme.sp.sm
            text: parent.modelData.name
            color: win.hue
            font.pixelSize: Theme.fontSize
            font.bold: true
          }
          Label {
            anchors { right: parent.right; rightMargin: Theme.sp.sm }
            y: Theme.sp.xxs
            text: parent.modelData.mods
            color: Theme.textLow
            font.pixelSize: Theme.textXs
            font.bold: true
          }
        }
      }
      Repeater {
        model: win.shape === "keys" ? win.items : []
        MouseArea {
          id: bind
          required property var modelData
          required property int index
          readonly property var at: win.place(index)
          x: at.x
          y: at.y
          width: at.w
          height: at.h
          hoverEnabled: true
          onPositionChanged: e => win.hoverAt(index, mapToItem(null, e.x, e.y))
          onClicked: win.choose(index, false)
          Label {
            x: Theme.sp.sm
            width: chips.x - 2 * x
            anchors.verticalCenter: parent.verticalCenter
            text: bind.modelData.title
            color: bind.index === win.current ? Theme.textHi : Theme.textBody
          }
          Row {
            id: chips
            anchors { right: parent.right; rightMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
            spacing: Theme.sp.xs
            Repeater {
              model: bind.modelData.keys
              Chip {
                required property string modelData
                text: modelData
                color: bind.index === win.current ? Theme.controlHover : Theme.control
              }
            }
          }
        }
      }
    }

    // ── nothing to show ──
    Column {
      id: nothing
      anchors.centerIn: parent
      width: parent.width
      spacing: Theme.sp.sm
      visible: win.items.length === 0
      Icon {
        anchors.horizontalCenter: parent.horizontalCenter
        glyph: Menus.query !== "" ? "\u{f0349}" : Menus.modeIcon
        size: Theme.display
        color: Theme.bg3
      }
      Label {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: Menus.loading ? "Loading…"
            : Menus.query !== "" ? "Nothing found"
            : Menus.mode === "clipboard" ? "Clipboard history is empty"
            : Menus.mode === "templates" ? "No templates yet: Ctrl + T on a clipboard entry (SUPER + V)"
            : "Nothing found"
        color: Theme.textLow
      }
    }
  }

  // ── the bottom line: what the keys do; the sections' words, or what the
  // selected one is ──
  Item {
    id: bottom
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.line }
    height: win.foot - Theme.line
    Rectangle { width: parent.width; height: Theme.line; color: Theme.control }

    Row {
      id: hintRow
      x: Theme.sp.lg - Theme.line
      height: parent.height + Theme.line
      spacing: Theme.sp.lg
      Repeater {
        model: win.hints
        MenuHint {
          required property var modelData
          anchors.verticalCenter: parent.verticalCenter
          keys: modelData.keys
          text: modelData.text
          hue: win.hue
          onActed: { modelData.run(); input.forceActiveFocus() }
        }
      }
    }

    Row {
      visible: win.shape === "home"
      anchors { right: parent.right; rightMargin: Theme.sp.md - Theme.line }
      height: parent.height + Theme.line
      Repeater {
        model: Menus.sections
        MouseArea {
          id: word
          required property var modelData
          width: name.implicitWidth + 2 * Theme.sp.sm - 2
          height: parent.height
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Menus.enter(modelData.mode)
          Label {
            id: name
            anchors.centerIn: parent
            text: word.modelData.word
            color: word.containsMouse ? Theme.bright(Theme.hue[word.modelData.mode]) : Theme.textLow
            font.pixelSize: Theme.textSm
            Behavior on color { CAnim {} }
          }
        }
      }
    }
    Label {
      visible: text !== ""
      anchors { right: parent.right; rightMargin: Theme.sp.lg - Theme.line; left: hintRow.right; leftMargin: Theme.sp.xl }
      height: parent.height + Theme.line
      horizontalAlignment: Text.AlignRight
      verticalAlignment: Text.AlignVCenter
      text: win.emoji ? win.on?.title ?? ""
          : win.shape === "list" && win.on?.emojis ? win.on.emojis[win.pick]?.title ?? ""
          : win.shape === "split" && win.on ? [Menus.preview.kind, Menus.preview.detail].filter(t => t).join(" · ") : ""
      color: Theme.textMid
      font.pixelSize: Theme.textSm
    }
  }
}
