// Menu.qml — the menu window for every mode in Menus.qml (rofi's job before).
// A search field and a list (a grid for emoji), dropping down from behind the
// bar under the clock (DropPanel.qml). One highlight glides to the selected
// row; the list scrolls after it. While a key is held down both jump instead:
// the repeats come faster than a glide takes, and it would trail behind.
//
//   type          search            Enter / click   choose
//   ↑ ↓  Tab      move              Esc             back / close
//   Ctrl + J / K  move              click outside   close
//   PgUp / PgDn   move a page       ← →             move (emoji grid)
//   Ctrl + T      clipboard: move the selected text to templates
//   Del           templates: delete the selected one (at the end of the search)

import QtQuick
import Quickshell

DropPanel {
  id: win

  name: "menu"
  centered: true
  exclusive: true
  cardWidth: Menus.width
  implicitWidth: 720                 // the widest mode (keybinds)
  cardHeight: search.height + (items.length > 0
    ? (Menus.grid ? gridHeight : listHeight(Math.min(items.length, Menus.lines)))
    : nothing.implicitHeight)
  maxHeight: search.height + (Menus.grid ? gridHeight : listHeight(Menus.lines))
  animateHeight: true
  onDismissed: Menus.close()

  readonly property var items: Menus.items
  readonly property int pad: Theme.sp.sm
  readonly property int rowH: Menus.mode === "clipboard" ? Theme.ctl.lg + Theme.sp.sm : Theme.ctl.lg
  readonly property int step: rowH + Theme.sp.xxs
  function listHeight(n) { return n * step - Theme.sp.xxs + 2 * pad }
  readonly property int cols: 10
  readonly property int cell: Math.floor((Menus.width - 2 * pad) / cols)
  readonly property int gridHeight: 6 * cell + 2 * pad + nameLine.height
  property int current: 0
  property bool still: true          // the highlight jumps (a new list) instead of gliding

  // Selection back to the top when the list changes.
  onItemsChanged: if (current >= items.length) current = Math.max(0, items.length - 1)
  Connections {
    target: Menus
    function onQueryChanged() { win.top() }
    function onOpened() { input.text = ""; listView.rebuild(); win.top(); input.forceActiveFocus() }
  }
  function top() {
    still = true
    current = 0
    scroll.stop(); listView.contentY = 0; gridView.contentY = 0
    still = false
  }
  Component.onCompleted: still = false

  // d items on; in the grid ↑ ↓ and the pages keep to their column
  function move(d, held) {
    if (items.length === 0) return
    const last = items.length - 1
    let to = current + d
    if (Menus.grid && Math.abs(d) >= cols) {
      const col = current % cols
      if (to < 0) to = col
      else if (to > last) to = last - last % cols + col
    }
    still = held
    current = Math.max(0, Math.min(last, to))
    show(held)
    still = false
  }
  // bring the selected one into view
  function show(jump) {
    const v = Menus.grid ? gridView : listView
    const size = Menus.grid ? cell : rowH
    const y = Menus.grid ? Math.floor(current / cols) * cell : current * step
    const from = scroll.running && scroll.target === v ? scroll.to : v.contentY
    const to = y < from ? y : y + size > from + v.height ? y + size - v.height : from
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

  // the selected row's second action (Ctrl + T / Del), shown on the row
  function action(i) {
    const a = items[i]?.action
    if (a) a.run()
  }

  function choose(i) {
    const it = items[i]
    if (!it || !Menus.open) return
    if (!it.act()) Menus.close()
  }

  // ── search ──
  Rectangle {
    id: search
    width: parent.width
    height: Theme.ctl.lg + Theme.sp.sm
    color: Theme.control

    Icon {
      id: modeIcon
      x: Theme.sp.lg
      anchors.verticalCenter: parent.verticalCenter
      glyph: Menus.modeIcon
      color: Theme.accent
    }

    TextInput {
      id: input
      anchors { left: modeIcon.right; leftMargin: Theme.sp.md; right: count.left; rightMargin: Theme.sp.md }
      anchors.verticalCenter: parent.verticalCenter
      color: Theme.textBody
      selectionColor: Theme.controlPressed
      selectedTextColor: Theme.textHi
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
      clip: true
      focus: true
      cursorDelegate: Rectangle { width: Theme.line; color: Theme.accent }
      renderType: Text.NativeRendering
      onTextChanged: if (Menus.open) Menus.query = text
      Component.onCompleted: forceActiveFocus()

      Label {
        visible: input.text === ""
        text: "Search " + Menus.title.toLowerCase() + "…"
        color: Theme.textOff
        font.pixelSize: Theme.fontSize
      }

      Keys.onPressed: e => {
        const ctrl = e.modifiers & Qt.ControlModifier
        const step = Menus.grid ? win.cols : 1
        if (e.key === Qt.Key_Escape) Menus.close()
        else if (ctrl && e.key === Qt.Key_T && Menus.mode === "clipboard") win.action(win.current)
        // Del inside the search text still deletes letters
        else if (e.key === Qt.Key_Delete && Menus.mode === "templates" && input.cursorPosition === input.text.length) win.action(win.current)
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.choose(win.current)
        else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab || (ctrl && (e.key === Qt.Key_J || e.key === Qt.Key_N))) win.move(step, e.isAutoRepeat)
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || (ctrl && (e.key === Qt.Key_K || e.key === Qt.Key_P))) win.move(-step, e.isAutoRepeat)
        else if (e.key === Qt.Key_PageDown) win.move(step * (Menus.grid ? 5 : Menus.lines), e.isAutoRepeat)
        else if (e.key === Qt.Key_PageUp) win.move(-step * (Menus.grid ? 5 : Menus.lines), e.isAutoRepeat)
        else if (Menus.grid && e.key === Qt.Key_Right) win.move(1, e.isAutoRepeat)
        else if (Menus.grid && e.key === Qt.Key_Left) win.move(-1, e.isAutoRepeat)
        else return
        e.accepted = true
      }
    }

    Label {
      id: count
      anchors { right: parent.right; rightMargin: Theme.sp.lg; verticalCenter: parent.verticalCenter }
      visible: Menus.query !== ""
      text: win.items.length
      color: Theme.textLow
      font.pixelSize: Theme.textSm
    }
  }

  // ── the highlight, under the rows ──
  // Behind the list and following its scrolling, not inside it: in there it
  // stopped being drawn once the list had scrolled.
  Item {
    id: marks
    readonly property Flickable view: Menus.grid ? gridView : listView
    visible: win.items.length > 0
    x: view.x
    y: view.y
    width: view.width
    height: view.height
    clip: true

    Rectangle {
      id: mark
      // its place in the list; what glides
      property real atX: Menus.grid ? win.current % win.cols * win.cell : 0
      property real atY: Menus.grid ? Math.floor(win.current / win.cols) * win.cell : win.current * win.step
      Behavior on atX { enabled: !win.still; Anim { kind: "hover" } }
      Behavior on atY { enabled: !win.still; Anim { kind: "hover" } }
      x: atX
      y: atY - marks.view.contentY
      width: Menus.grid ? win.cell : marks.width
      height: Menus.grid ? win.cell : win.rowH
      radius: Theme.radius
      color: Theme.controlHover
      Rectangle {               // at the left of a row, under an emoji
        y: Menus.grid ? parent.height - height : 0
        width: Menus.grid ? parent.width : Theme.stripe
        height: Menus.grid ? Theme.stripe : parent.height
        color: Theme.accent
      }
    }
  }

  // ── list ──
  ListView {
    id: listView
    visible: !Menus.grid
    x: win.pad
    y: search.height + win.pad
    width: parent.width - 2 * win.pad
    height: Math.max(0, win.listHeight(Math.min(win.items.length, Menus.lines)) - 2 * win.pad)
    clip: true
    spacing: Theme.sp.xxs
    // A new model puts the list back at the top. When it's only read again
    // (clipboard, templates, keybinds) it has to stay where it was, or the
    // selected row is left out of sight. (A search goes to the top: top().)
    readonly property var rows: Menus.grid ? [] : win.items
    // another menu's rows can be taller (clipboard): lay them out afresh, or
    // the first row doesn't end up at 0, where the highlight expects it
    function rebuild() { model = []; model = rows }
    onRowsChanged: {
      const y = contentY
      model = rows
      const n = rows.length
      contentY = Math.max(0, Math.min(y, (n - Math.min(n, Menus.lines)) * win.step))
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
      onChosen: win.choose(index)
      onActed: win.action(index)
    }
  }

  GridView {
    id: gridView
    visible: Menus.grid && win.items.length > 0
    x: win.pad
    y: search.height + win.pad
    width: win.cols * win.cell
    height: 6 * win.cell
    clip: true
    cellWidth: win.cell
    cellHeight: win.cell
    model: Menus.grid ? win.items : []
    boundsBehavior: Flickable.StopAtBounds
    onMovementStarted: scroll.stop()

    delegate: MouseArea {
      id: cellMouse
      required property var modelData
      required property int index
      width: win.cell
      height: win.cell
      hoverEnabled: true
      onPositionChanged: e => win.hoverAt(index, mapToItem(null, e.x, e.y))
      onClicked: win.choose(index)
      Text {
        anchors.centerIn: parent
        text: cellMouse.modelData.icon
        font.pixelSize: Theme.display
        scale: cellMouse.pressed ? 0.88 : 1
        Behavior on scale { Anim { kind: "hover" } }
      }
    }
  }

  // emoji: the selected one's name
  Label {
    id: nameLine
    visible: gridView.visible
    x: Theme.sp.lg
    y: gridView.y + gridView.height
    width: parent.width - 2 * Theme.sp.lg
    height: Theme.ctl.md
    verticalAlignment: Text.AlignVCenter
    text: win.items[win.current]?.title ?? ""
    color: Theme.textMid
    font.pixelSize: Theme.textSm
  }

  // ── nothing to show ──
  Column {
    id: nothing
    y: search.height
    width: parent.width
    topPadding: Theme.sp.xl
    bottomPadding: Theme.sp.xl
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
