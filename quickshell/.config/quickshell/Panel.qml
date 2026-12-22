// Panel.qml — the notification history, dropping down in the top-right corner.
// Open it from the bell in the bar (or right-click the do-not-disturb toggle,
// or `qs ipc call notifs panel`). Click outside or press Esc to close.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: panel

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
          ?? Quickshell.screens[0]

  anchors { top: true; right: true }
  margins { top: 4; right: 4 }
  // Over a fullscreen window the bar is hidden but keeps its space (Bar.qml):
  // ignore that space and go up to the top, as when SUPER + B hides the bar.
  readonly property bool fullscreen: Fullscreen.on(screen?.name ?? "")
  exclusionMode: fullscreen ? ExclusionMode.Ignore : ExclusionMode.Normal
  exclusiveZone: 0
  // and over the fullscreen window, like the menus
  WlrLayershell.layer: fullscreen ? WlrLayer.Overlay : WlrLayer.Top
  WlrLayershell.namespace: "quickshell-notifications"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

  implicitWidth: 380
  implicitHeight: Math.min(box.implicitHeight, (screen?.height ?? 1080) * 0.75)
  color: "transparent"

  HyprlandFocusGrab {
    active: true
    windows: [panel]
    onCleared: Notifs.panelOpen = false
  }

  Rectangle {
    id: box
    anchors.fill: parent
    implicitHeight: col.implicitHeight + 2 * 14
    color: Theme.barBg
    border.width: Theme.border
    border.color: Theme.bg1
    focus: true
    Keys.onEscapePressed: Notifs.panelOpen = false

    // accent line along the top, like the tooltips
    Rectangle { width: parent.width; height: Theme.border; color: Theme.aqua }

    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { NumberAnimation { duration: 150 } }

    Column {
      id: col
      x: 10
      y: 14
      width: parent.width - 20
      spacing: 10

      // header: title · count, do not disturb, clear
      Item {
        width: parent.width
        height: 26

        Row {
          x: 4
          spacing: 8
          anchors.verticalCenter: parent.verticalCenter
          Text {
            text: "Notifications"
            color: Theme.fg0
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.bold: true
            renderType: Text.NativeRendering
          }
          Text {
            visible: Notifs.history.length > 0
            text: Notifs.history.length
            color: Theme.gray
            font.family: Theme.font
            font.pixelSize: Theme.textMd
            renderType: Text.NativeRendering
            anchors.verticalCenter: parent.verticalCenter
          }
        }

        Row {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          PanelButton {
            icon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
            label: "Do not disturb"
            on: Notifs.dnd
            onClicked: Notifs.toggleDnd()
          }
          PanelButton {
            visible: Notifs.history.length > 0
            icon: "\u{f0a7a}"
            label: "Clear"
            onClicked: Notifs.clearAll()
          }
        }
      }

      // empty
      Column {
        visible: Notifs.history.length === 0
        width: parent.width
        topPadding: 18
        bottomPadding: 22
        spacing: 6
        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "\u{f009a}"
          color: Theme.bg2
          font.family: Theme.font
          font.pixelSize: Theme.display
          renderType: Text.NativeRendering
        }
        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "All caught up"
          color: Theme.gray
          font.family: Theme.font
          font.pixelSize: Theme.textMd
          renderType: Text.NativeRendering
        }
      }

      ListView {
        id: list
        visible: count > 0
        width: parent.width
        height: Math.min(contentHeight, (panel.screen?.height ?? 1080) * 0.75 - 14 * 2 - 36)
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds

        model: ScriptModel { values: [...Notifs.history] }
        delegate: NotifCard {
          required property var modelData
          width: list.width
          notif: modelData
          popup: false
        }

        remove: Transition {
          ParallelAnimation {
            NumberAnimation { property: "x"; to: 60; duration: 160; easing.type: Easing.InCubic }
            NumberAnimation { property: "opacity"; to: 0; duration: 140 }
          }
        }
        displaced: Transition {
          NumberAnimation { property: "y"; duration: 180; easing.type: Easing.OutCubic }
        }
      }
    }
  }
}
