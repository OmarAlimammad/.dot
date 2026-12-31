// ShotPreview.qml — the card after a screenshot (Shot.qml), bottom-right:
//
//   ┌──────────────────────────┐
//   │        [the shot]      󰅖 │   click = open it; drag it into an app
//   │ 󰄀 Saved · 1280 × 720 󰏫󰆴 │   = drop the file there; 󰏫 = draw on it
//   └──────────────────────────┘   (ShotEditor.qml), 󰆴 = clipboard only: the
//                                  file goes, the picture stays copied
//
// A finished recording (Record.qml) gets the same card, with its first frame
// and its length, and no pencil.
//
// It slides in from the screen's edge (Reveal.qml) and goes away after 5 s (not while the pointer is on it); 󰅖 or a
// right-click hides it at once.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: win

  required property Reveal reveal

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
          ?? Quickshell.screens[0]

  anchors { bottom: true; right: true }
  margins.bottom: Theme.gap             // Hyprland's gaps_out
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "quickshell-shot-preview"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  implicitWidth: card.width + Theme.gap
  implicitHeight: card.height
  color: "transparent"
  mask: reveal.open ? onCard : nothing
  Region { id: nothing }
  Region { id: onCard; item: hold }
  // to the screen's edge: the gap there must not click the window behind
  MouseArea { id: hold; x: card.x; width: win.width - x; height: card.height; acceptedButtons: Qt.AllButtons }

  FirstFrame { reveal: win.reveal }

  readonly property int thumbW: 280
  // the shot fits in 280 × 180
  readonly property real aspect: Shot.shotH > 0 ? Shot.shotW / Shot.shotH : 16 / 9
  readonly property int thumbH: Math.round(Math.min(180, thumbW / aspect))

  Timer {
    id: timeout
    interval: 5000
    running: win.reveal.open && !hover.hovered && !drag.active
    onTriggered: Shot.previewing = false
  }
  // a new shot while the card is up: start the 5 s again
  Connections {
    target: Shot
    function onSerialChanged() { timeout.restart() }
  }

  Card {
    id: card
    x: Math.round(win.width * (1 - win.reveal.progress))
    width: win.thumbW + 2 * Theme.sp.md
    height: column.implicitHeight + 2 * Theme.sp.md
    border.color: hover.hovered ? Theme.controlHover : Theme.cardEdge
    Behavior on border.color { CAnim {} }

    HoverHandler { id: hover }

    Column {
      id: column
      x: Theme.sp.md
      y: Theme.sp.md
      spacing: Theme.sp.sm

      // the shot
      Rectangle {
        id: thumb
        width: win.thumbW
        height: win.thumbH
        color: Theme.well

        Image {
          anchors.fill: parent
          source: Shot.thumb !== "" ? "file://" + Shot.thumb : ""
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

      // Copied & saved  1280 × 720              󰆴
      Item {
        width: win.thumbW
        height: Theme.ctl.sm

        Row {
          anchors.verticalCenter: parent.verticalCenter
          spacing: Theme.sp.sm
          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: "Copied & saved"
            color: Theme.ok
            font.pixelSize: Theme.textSm
            font.bold: true
          }
          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: Shot.video ? Shot.length : Shot.shotW + " × " + Shot.shotH
            color: Theme.textLow
            font.pixelSize: Theme.textSm
          }
        }

        Row {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          Button {
            visible: !Shot.video
            size: Theme.ctl.sm
            ghost: true
            icon: "\u{f03eb}"
            onClicked: Shot.annotate()
          }
          Button {
            size: Theme.ctl.sm
            ghost: true
            danger: true
            icon: "\u{f01b4}"
            onClicked: Shot.remove()
          }
        }
      }
    }

    // over the shot's corner, away from the bin: the file stays
    Button {
      anchors { top: parent.top; right: parent.right; margins: Theme.sp.md }
      size: Theme.ctl.sm
      icon: "\u{f0156}"
      onClicked: Shot.previewing = false
    }
  }
}
