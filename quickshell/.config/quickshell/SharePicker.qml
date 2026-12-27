// SharePicker.qml — "what do you want to share?", when an app asks for the
// screen (Share.qml): the screens (or a part of one), the windows and the
// workspaces, each with its picture. It drops down from behind the bar like
// the menus (DropPanel.qml). One aqua frame glides to the selected card, and
// that window's picture is live.
//
//   click / Enter    share it          ← ↑ ↓ → or H J K L   move
//   Tab, 1 2 3       the other tabs    R    remember it for this app
//   Esc / click outside   cancel: the app gets nothing

import QtQuick

DropPanel {
  id: win

  name: "share"
  centered: true
  exclusive: true
  cardWidth: 760
  cardHeight: bars + 2 * pad + gridHeight
  maxHeight: bars + 2 * pad + 3 * (cardH(3) + space) - space
  animateHeight: true
  onDismissed: Share.cancel()

  readonly property int pad: Theme.sp.md
  readonly property int space: Theme.sp.sm           // between the cards
  readonly property int caption: Theme.ctl.lg + Theme.sp.sm   // under a card's picture
  readonly property int bars: head.height + foot.height

  // two big cards in a row, or three; the pictures are 16:9
  readonly property var items: Share.items
  readonly property int cols: items.length > 2 ? 3 : 2
  readonly property int rows: Math.ceil(items.length / cols)
  function cardW(n) { return Math.floor((cardWidth - 2 * pad - (n - 1) * space) / n) }
  function cardH(n) { return Math.round(cardW(n) * 9 / 16) + caption }
  readonly property int cellW: cardW(cols) + space
  readonly property int cellH: cardH(cols) + space
  readonly property int gridHeight: Math.min(rows, 3) * cellH - space

  property int current: 0
  property bool still: true            // the frame jumps (another tab) instead of gliding
  Component.onCompleted: still = false

  function top() {
    still = true
    current = 0
    scroll.stop()
    grid.contentY = 0
    still = false
  }
  Connections {
    target: Share
    function onTabChanged() { win.top() }
    function onDirChanged() { if (Share.dir !== "") win.top() }
  }

  function turn(d) {
    const n = Share.tabs.length
    const i = Share.tabs.findIndex(t => t.id === Share.tab)
    Share.tab = Share.tabs[(i + d + n) % n].id
  }
  function move(dx, dy) {
    const last = items.length - 1
    const to = current + dx + dy * cols
    // down from the last full row: onto the last card, not nowhere
    if (dy > 0 && to > last && Math.floor(current / cols) < rows - 1) current = last
    else if (to >= 0 && to <= last) current = to
    const y = Math.floor(current / cols) * cellH
    const from = scroll.running ? scroll.to : grid.contentY
    const goal = y < from ? y : y + cellH - space > from + grid.height ? y + cellH - space - grid.height : from
    if (goal === from) return
    scroll.stop()
    scroll.to = goal
    scroll.start()
  }
  Anim { id: scroll; target: grid; property: "contentY"; kind: "hover" }

  // hover selects, but only once the mouse really moved (as in Search.qml)
  property point lastMouse: Qt.point(-1, -1)
  function hoverAt(i, p) {
    const first = lastMouse.x < 0
    if (!first && Math.abs(p.x - lastMouse.x) < 1 && Math.abs(p.y - lastMouse.y) < 1) return
    lastMouse = p
    if (!first) current = i
  }

  Item {
    id: keys
    focus: true
    Component.onCompleted: forceActiveFocus()
    Keys.onPressed: e => {
      const k = e.key
      if (k === Qt.Key_Escape) Share.cancel()
      else if (k === Qt.Key_Return || k === Qt.Key_Enter) { if (!e.isAutoRepeat) Share.choose(win.items[win.current]) }
      else if (k === Qt.Key_Tab) win.turn(1)
      else if (k === Qt.Key_Backtab) win.turn(-1)
      else if (k === Qt.Key_Left || k === Qt.Key_H) win.move(-1, 0)
      else if (k === Qt.Key_Right || k === Qt.Key_L) win.move(1, 0)
      else if (k === Qt.Key_Up || k === Qt.Key_K) win.move(0, -1)
      else if (k === Qt.Key_Down || k === Qt.Key_J) win.move(0, 1)
      else if (k === Qt.Key_R) { if (!e.isAutoRepeat) Share.remember = !Share.remember }
      else if (k >= Qt.Key_1 && k < Qt.Key_1 + Share.tabs.length) Share.tab = Share.tabs[k - Qt.Key_1].id
      else return
      e.accepted = true
    }
  }

  // ── the title and the tabs ──
  Rectangle {
    id: head
    width: parent.width
    height: Theme.ctl.lg + Theme.sp.sm
    color: Theme.control

    Icon {
      id: headIcon
      x: Theme.sp.lg
      anchors.verticalCenter: parent.verticalCenter
      glyph: "\u{f1483}"
      color: Theme.accent
    }
    Label {
      anchors { left: headIcon.right; leftMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
      text: "What do you want to share?"
      color: Theme.textHi
      font.pixelSize: Theme.fontSize
      font.bold: true
    }
    Row {
      anchors { right: parent.right; rightMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
      spacing: Theme.sp.xs
      Repeater {
        model: Share.tabs
        Button {
          required property var modelData
          icon: modelData.icon
          text: modelData.label
          raised: true
          ghost: true
          on: Share.tab === modelData.id
          onClicked: Share.tab = modelData.id
        }
      }
    }
  }

  // ── the cards ──
  GridView {
    id: grid
    // a single card sits in the middle
    x: win.pad + (win.items.length === 1 ? Math.round(win.cellW / 2) : 0)
    y: head.height + win.pad
    width: win.cols * win.cellW
    height: win.gridHeight
    clip: true
    cellWidth: win.cellW
    cellHeight: win.cellH
    model: win.items
    boundsBehavior: Flickable.StopAtBounds
    onMovementStarted: scroll.stop()

    delegate: ShareCard {
      required property var modelData
      required property int index
      width: win.cellW - win.space
      height: win.cellH - win.space
      item: modelData
      caption: win.caption
      selected: index === win.current
      onHovered: p => win.hoverAt(index, p)
      onChosen: Share.choose(modelData)
    }
  }

  // the frame around the selected one: over the grid and following its
  // scrolling, not inside it: in there it stopped being drawn once the list had scrolled
  Item {
    x: grid.x
    y: grid.y
    width: grid.width
    height: grid.height
    clip: true
    Rectangle {
      property real atX: win.current % win.cols * win.cellW
      property real atY: Math.floor(win.current / win.cols) * win.cellH
      Behavior on atX { enabled: !win.still; Anim { kind: "hover" } }
      Behavior on atY { enabled: !win.still; Anim { kind: "hover" } }
      x: atX
      y: atY - grid.contentY
      width: win.cellW - win.space
      height: win.cellH - win.space
      color: "transparent"
      radius: Theme.radius
      border.width: Theme.line
      border.color: Theme.accent
    }
  }

  // ── remember, cancel ──
  Item {
    id: foot
    anchors.bottom: parent.bottom
    width: parent.width
    height: Theme.ctl.md + Theme.sp.md

    Button {
      x: win.pad
      icon: Share.remember ? "\u{f0132}" : "\u{f0131}"
      text: "Remember for this app  R"
      on: Share.remember
      onClicked: Share.remember = !Share.remember
    }
    Label {
      x: win.pad + 236
      height: Theme.ctl.md
      verticalAlignment: Text.AlignVCenter
      visible: Share.remember
      text: "it can share this again without asking"
      color: Theme.textLow
      font.pixelSize: Theme.textSm
    }
    Button {
      anchors { right: parent.right; rightMargin: win.pad }
      text: "Cancel  Esc"
      onClicked: Share.cancel()
    }
  }
}
