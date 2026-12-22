// Menu.qml — the menu window for every mode in Menus.qml (rofi's job before).
// A search field and a list (a grid for emoji), dropping down from under the
// clock. Hyprland slides it in from the top of the screen (layerrules.lua),
// behind the bar: the bar is on the overlay layer, the menu on the top one.
// Over a fullscreen window (no bar then) the menu takes the overlay layer,
// or the window would hide it.
//
//   type          search            Enter / click   choose
//   ↑ ↓  Tab      move              Esc             back / close
//   Ctrl + J / K  move              click outside   close
//   PgUp / PgDn   move a page       ← →             move (emoji grid)
//   Ctrl + T      clipboard: move the selected text to templates
//   Del           templates: delete the selected one (at the end of the search)

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: win

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
          ?? Quickshell.screens[0]

  // Only as big as the card can get, centered under the bar (4px gap, like
  // the settings panel): Hyprland slides the whole window, so it mustn't
  // cover the screen. One fixed size while open (the card shrinks inside
  // it as you type: resizing the surface every frame makes it jump); only
  // the card takes clicks.
  // Over a fullscreen window the bar is hidden but keeps its space (see
  // Bar.qml): the menu ignores that space and goes up to the top, as when
  // SUPER + B hides the bar.
  readonly property bool fullscreen: Fullscreen.on(screen?.name ?? "")
  anchors.top: true
  margins.top: 4
  exclusionMode: fullscreen ? ExclusionMode.Ignore : ExclusionMode.Normal
  exclusiveZone: 0
  WlrLayershell.layer: fullscreen ? WlrLayer.Overlay : WlrLayer.Top
  WlrLayershell.namespace: "quickshell-menu"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
  implicitWidth: 720                 // the widest mode (keybinds)
  implicitHeight: card.maxH
  color: "transparent"
  mask: Region { item: card }

  // Click outside (anywhere else, the bar too): close.
  HyprlandFocusGrab {
    active: true
    windows: [win]
    onCleared: Menus.close()
  }

  readonly property var items: Menus.items
  readonly property int rowH: Menus.mode === "clipboard" ? 46 : 40
  readonly property int cols: 10
  property int current: 0

  // Selection back to the top when the list changes.
  onItemsChanged: if (current >= items.length) current = Math.max(0, items.length - 1)
  Connections {
    target: Menus
    function onQueryChanged() { win.current = 0 }
    function onModeChanged() { win.current = 0; input.text = ""; input.forceActiveFocus() }
  }

  function move(d) {
    if (items.length === 0) return
    current = Math.max(0, Math.min(items.length - 1, current + d))
    if (!Menus.grid) listView.positionViewAtIndex(current, ListView.Contain)
  }
  // Hover selects only when the mouse really moved: rows redrawn under a
  // resting pointer (a toggle flipping, the list changing) mustn't steal the
  // selection.
  property point lastMouse: Qt.point(-1, -1)
  function hoverAt(i, p) {
    const first = lastMouse.x < 0
    const moved = p.x !== lastMouse.x || p.y !== lastMouse.y
    lastMouse = p
    if (!first && moved) current = i   // the first event only says where it rests
  }

  // the selected row's second action (Ctrl + T / Del), shown on the row
  function action(i) {
    const a = items[i]?.action
    if (a) a.run()
  }

  function choose(i) {
    const it = items[i]
    if (!it) return
    if (!it.act()) Menus.close()
  }

  Rectangle {
    id: card
    width: Menus.width
    // the card's top stays put while the list shrinks as you type
    // the tallest it gets: every row (or the whole grid) showing
    readonly property int maxH: search.height + (Menus.grid ? gridHeight : Menus.lines * (win.rowH + 4) - 4 + 20) + 2 * Theme.border
    // emoji: 10 padding, 6 rows of 50, 8 gap, the name line, 12 padding
    readonly property int gridHeight: 10 + 6 * 50 + 8 + nameLine.implicitHeight + 12
    x: Math.round((parent.width - width) / 2)
    height: body.implicitHeight + Theme.border * 2
    color: Theme.barBg
    border.width: Theme.border
    border.color: Theme.bg1

    // swallow clicks so they don't close the menu
    MouseArea { anchors.fill: parent }

    // fades in like the settings panel (Hyprland does the slide)
    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { NumberAnimation { duration: 160 } }
    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

    Column {
      id: body
      x: Theme.border
      y: Theme.border
      width: parent.width - 2 * Theme.border

      // ── search ──
      Rectangle {
        id: search
        width: parent.width
        height: 46
        color: Theme.bg1

        Text {
          id: modeIcon
          x: 14
          anchors.verticalCenter: parent.verticalCenter
          text: Menus.modeIcon
          color: Theme.yellow
          font.family: Theme.font
          font.pixelSize: Theme.iconSm
          renderType: Text.NativeRendering
        }

        TextInput {
          id: input
          anchors { left: modeIcon.right; leftMargin: 12; right: count.left; rightMargin: 12 }
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.fg1
          selectionColor: Theme.bg3
          selectedTextColor: Theme.fg0
          font.family: Theme.font
          font.pixelSize: Theme.fontSize
          clip: true
          focus: true
          cursorDelegate: Rectangle { width: 2; color: Theme.yellow }
          renderType: Text.NativeRendering
          onTextChanged: Menus.query = text
          Component.onCompleted: forceActiveFocus()

          Text {
            visible: input.text === ""
            text: "Search " + Menus.title.toLowerCase() + "…"
            color: Theme.bg4
            font: input.font
            renderType: Text.NativeRendering
          }

          Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier
            const step = Menus.grid ? win.cols : 1
            if (e.key === Qt.Key_Escape) Menus.close()
            else if (ctrl && e.key === Qt.Key_T && Menus.mode === "clipboard") win.action(win.current)
            // Del inside the search text still deletes letters
            else if (e.key === Qt.Key_Delete && Menus.mode === "templates" && input.cursorPosition === input.text.length) win.action(win.current)
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.choose(win.current)
            else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab || (ctrl && (e.key === Qt.Key_J || e.key === Qt.Key_N))) win.move(step)
            else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || (ctrl && (e.key === Qt.Key_K || e.key === Qt.Key_P))) win.move(-step)
            else if (e.key === Qt.Key_PageDown) win.move(step * (Menus.grid ? 5 : Menus.lines))
            else if (e.key === Qt.Key_PageUp) win.move(-step * (Menus.grid ? 5 : Menus.lines))
            else if (Menus.grid && e.key === Qt.Key_Right) win.move(1)
            else if (Menus.grid && e.key === Qt.Key_Left) win.move(-1)
            else return
            e.accepted = true
          }
        }

        Text {
          id: count
          anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
          visible: Menus.query !== ""
          text: win.items.length
          color: Theme.gray
          font.family: Theme.font
          font.pixelSize: Theme.textSm
          renderType: Text.NativeRendering
        }
      }

      // ── list ──
      Item {
        width: parent.width
        height: Menus.grid ? card.gridHeight : listView.height + 20
        visible: win.items.length > 0

        ListView {
          id: listView
          visible: !Menus.grid
          x: 10; y: 10
          width: parent.width - 20
          height: Math.min(win.items.length, Menus.lines) * (win.rowH + 4) - 4
          clip: true
          spacing: 4
          model: Menus.grid ? [] : win.items
          currentIndex: win.current
          boundsBehavior: Flickable.StopAtBounds
          highlightMoveDuration: 0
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
          visible: Menus.grid
          x: 10; y: 10
          width: parent.width - 20
          height: 6 * 50
          clip: true
          cellWidth: width / win.cols
          cellHeight: 50
          model: Menus.grid ? win.items : []
          currentIndex: win.current
          boundsBehavior: Flickable.StopAtBounds
          highlightMoveDuration: 0
          delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property bool selected: index === win.current
            width: gridView.cellWidth
            height: gridView.cellHeight
            color: selected ? Theme.bg2 : cellMouse.containsMouse ? Theme.bg1 : "transparent"
            Text {
              anchors.centerIn: parent
              text: modelData.icon
              font.pixelSize: Theme.display
            }
            Rectangle {
              visible: parent.selected
              anchors.bottom: parent.bottom
              width: parent.width; height: 3
              color: Theme.yellow
            }
            MouseArea {
              id: cellMouse
              anchors.fill: parent
              hoverEnabled: true
              onPositionChanged: e => win.hoverAt(index, mapToItem(null, e.x, e.y))
              onClicked: win.choose(index)
            }
          }
        }

        // emoji: the selected one's name
        Text {
          id: nameLine
          visible: Menus.grid
          x: 14
          y: gridView.y + gridView.height + 8
          width: parent.width - 28
          text: win.items[win.current]?.title ?? ""
          color: Theme.gray
          elide: Text.ElideRight
          font.family: Theme.font
          font.pixelSize: Theme.textSm
          renderType: Text.NativeRendering
        }
      }

      // ── nothing found ──
      Text {
        visible: win.items.length === 0
        width: parent.width
        topPadding: 18
        bottomPadding: 18
        horizontalAlignment: Text.AlignHCenter
        text: Menus.query !== "" ? "Nothing found"
            : Menus.mode === "clipboard" ? "Clipboard history is empty"
            : Menus.mode === "templates" ? "No templates yet: Ctrl + T on a clipboard entry (SUPER + V)"
            : "Nothing found"
        color: Theme.gray
        font.family: Theme.font
        font.pixelSize: Theme.textMd
        renderType: Text.NativeRendering
      }
    }

    // accent line along the top, like the settings panel
    Rectangle { width: parent.width; height: Theme.border; color: Theme.yellow }

    // Keep the grid's selection in view.
    Connections {
      target: win
      function onCurrentChanged() { if (Menus.grid) gridView.positionViewAtIndex(win.current, GridView.Contain) }
    }
  }
}
