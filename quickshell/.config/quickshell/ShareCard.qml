// ShareCard.qml — one thing to share (SharePicker.qml): its picture, and under
// it the title and a quiet second line.
//
//   screen     how it looked when the app asked (no picker in the picture)
//   region     just an icon
//   window     captured by Hyprland, wherever the window is; live while selected
//   workspace  its windows in their places, over the wallpaper
//
// A capture is as big as the window, and drawn straight to a card's size it
// gets jagged: it's drawn `over` times the size first, then shrunk with mipmaps.

import QtQuick
import Quickshell.Wayland

MouseArea {
  id: root

  required property var item
  required property int caption        // the height under the picture
  property bool selected: false
  signal hovered(point scenePos)
  signal chosen()


  hoverEnabled: true
  cursorShape: Qt.PointingHandCursor
  onPositionChanged: e => hovered(mapToItem(null, e.x, e.y))
  onClicked: chosen()

  Rectangle {
    anchors.fill: parent
    radius: Theme.radius
    color: root.pressed ? Theme.controlPressed : root.selected ? Theme.controlHover : Theme.control
    Behavior on color { CAnim {} }
  }

  // ── the picture ──
  readonly property int over: 4
  Rectangle {
    id: box
    x: Theme.line
    y: Theme.line
    width: parent.width - 2 * Theme.line
    height: parent.height - root.caption - Theme.line
    color: Theme.bg0h
    clip: true

    Loader {
      anchors.fill: parent
      sourceComponent: ({ screen: still, window: live, workspace: space })[root.item.kind] ?? sign
    }
  }

  Component {
    id: sign
    Item {
      Icon {
        anchors.centerIn: parent
        glyph: root.item.icon
        size: 2 * Theme.display
        color: root.selected ? Theme.accent : Theme.textMid
      }
    }
  }

  Component {
    id: still
    Image {
      source: root.item.image
      sourceSize.width: 2 * box.width
      mipmap: true
      fillMode: Image.PreserveAspectFit
      asynchronous: true
      cache: false
    }
  }

  Component {
    id: live
    Item {
      // until the picture is there (or if there's none to be had)
      Image {
        anchors.centerIn: parent
        visible: !shot.hasContent
        width: 48
        height: 48
        sourceSize: Qt.size(96, 96)
        source: root.item.image
        asynchronous: true
      }
      Item {
        width: parent.width * root.over
        height: parent.height * root.over
        scale: 1 / root.over
        transformOrigin: Item.TopLeft
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true
        ScreencopyView {
          id: shot
          anchors.centerIn: parent
          constraintSize: Qt.size(parent.width, parent.height)
          captureSource: Share.toplevel(root.item.address)
          live: root.selected && Share.open
        }
      }
    }
  }

  Component {
    id: space
    Item {
      id: desk
      readonly property real zoom: Math.min(width / root.item.w, height / root.item.h) * root.over
      Item {
        anchors.centerIn: parent
        width: root.item.w * desk.zoom
        height: root.item.h * desk.zoom
        scale: 1 / root.over
        layer.enabled: true               // (it clips, too)
        layer.smooth: true
        layer.mipmap: true
        Image {
          anchors.fill: parent
          source: "file://" + Lock.wallpaper
          sourceSize.width: root.over * box.width
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
        }
        Repeater {
          model: root.item.on
          ScreencopyView {
            required property var modelData
            x: modelData.x * desk.zoom
            y: modelData.y * desk.zoom
            width: modelData.w * desk.zoom
            height: modelData.h * desk.zoom
            captureSource: Share.toplevel(modelData.address)
          }
        }
      }
    }
  }

  // ── what it is ──
  Item {
    anchors.bottom: parent.bottom
    width: parent.width
    height: root.caption

    Item {
      id: sigil
      x: Theme.sp.md
      width: Theme.iconLg
      height: parent.height
      Image {
        visible: root.item.kind === "window"
        anchors.centerIn: parent
        width: Theme.iconLg
        height: Theme.iconLg
        sourceSize: Qt.size(2 * width, 2 * height)
        source: visible ? root.item.image : ""
        asynchronous: true
      }
      Icon {
        visible: root.item.kind !== "window"
        anchors.centerIn: parent
        glyph: root.item.icon ?? ""
        color: root.selected ? Theme.accent : Theme.textMid
      }
    }
    Column {
      anchors { left: sigil.right; leftMargin: Theme.sp.sm; right: parent.right; rightMargin: Theme.sp.md }
      anchors.verticalCenter: parent.verticalCenter
      Label {
        width: parent.width
        text: root.item.title
        color: root.selected ? Theme.textHi : Theme.textBody
        font.bold: true
      }
      Label {
        width: parent.width
        text: root.item.sub
        color: root.selected ? Theme.textMid : Theme.textLow
        font.pixelSize: Theme.textXs
      }
    }
  }
}
