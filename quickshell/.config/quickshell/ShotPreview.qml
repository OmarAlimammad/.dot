// ShotPreview.qml — the card after a screenshot (Shot.qml), bottom-right:
//
//   ┌──────────────────────────┐
//   │        [the shot]        │   click = open it; drag it into an app
//   │ 󰄀 Saved · 1280 × 720  󰆴 │   = drop the file there; 󰆴 = delete it
//   └──────────────────────────┘   (on hover)
//
// It goes away after 5 s (not while the pointer is on it); right-click
// hides it at once.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: win

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
          ?? Quickshell.screens[0]

  anchors { bottom: true; right: true }
  margins { bottom: 4; right: 4 }       // Hyprland's gaps_out
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "quickshell-shot-preview"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  implicitWidth: card.width
  implicitHeight: card.height
  color: "transparent"

  readonly property int thumbW: 280
  // the shot fits in 280 × 180
  readonly property real aspect: Shot.shotH > 0 ? Shot.shotW / Shot.shotH : 16 / 9
  readonly property int thumbH: Math.round(Math.min(180, thumbW / aspect))

  Timer {
    id: timeout
    interval: 5000
    running: !hover.hovered && !drag.active
    onTriggered: Shot.previewing = false
  }
  // a new shot while the card is up: start the 5 s again
  Connections {
    target: Shot
    function onSerialChanged() { timeout.restart() }
  }

  Rectangle {
    id: card
    width: win.thumbW + 2 * 10
    height: column.implicitHeight + 2 * 10
    color: Theme.barBg
    border.width: Theme.border
    border.color: hover.hovered ? Theme.bg2 : Theme.bg1
    Behavior on border.color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    Column {
      id: column
      x: 10
      y: 10
      spacing: 8

      // the shot
      Rectangle {
        id: thumb
        width: win.thumbW
        height: win.thumbH
        color: Theme.bg0h

        Image {
          anchors.fill: parent
          source: Shot.file !== "" ? "file://" + Shot.file : ""
          sourceSize.width: win.thumbW * 2          // decode small, it's a thumbnail
          fillMode: Image.PreserveAspectFit
          cache: false
          asynchronous: true
          smooth: true
          mipmap: true
        }

        // drag the file into another app
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction
        Drag.mimeData: ({ "text/uri-list": "file://" + Shot.file })
        Drag.active: drag.active
        Drag.onDragFinished: Shot.previewing = false

        DragHandler {
          id: drag
          target: null
        }

        TapHandler {
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          onTapped: (point, button) => {
            if (button === Qt.RightButton) Shot.previewing = false
            else Shot.open()
          }
        }
      }

      // 󰄀 Saved · 1280 × 720                    󰆴
      Item {
        width: win.thumbW
        height: 18

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "\u{f0100}  " + (Shot.shotClip ? "Copied" : "Copied & saved")
                + "  ·  " + Shot.shotW + " × " + Shot.shotH
          textFormat: Text.PlainText
          color: Theme.fg1
          font.family: Theme.font
          font.pixelSize: Theme.textSm
          font.bold: true
          renderType: Text.NativeRendering
        }

        Text {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          visible: !Shot.shotClip
          text: "\u{f01b4}"
          color: trash.containsMouse ? Theme.redB : Theme.fg4
          opacity: hover.hovered ? 1 : 0
          Behavior on opacity { NumberAnimation { duration: 120 } }
          font.family: Theme.font
          font.pixelSize: Theme.iconSm
          renderType: Text.NativeRendering

          MouseArea {
            id: trash
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Shot.remove()
          }
        }
      }
    }
  }
}
