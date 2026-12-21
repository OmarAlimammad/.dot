// Fold.qml — a list that unfolds under its tile or slider in the settings
// panel: a small header (title, buttons), an error or empty line, and the rows
// (the children). Slides open and closed.

import QtQuick

Item {
  id: root

  property bool open: false
  property string title: ""
  property var buttons: []             // [{ label, act }]
  property string error: ""
  property string empty: ""            // shown instead of the rows when set
  property int gap: 12                 // space above it, part of the slide
  property int focusIndex: -1          // the header button with keyboard focus
  default property alias rows: list.data

  width: parent?.width ?? 0
  height: open ? body.implicitHeight + gap : 0
  visible: height > 0
  clip: true
  Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

  Rectangle {
    id: body
    y: root.gap
    width: parent.width
    implicitHeight: inner.implicitHeight + 12
    color: Theme.bg0h

    Column {
      id: inner
      y: 6
      width: parent.width

      Item {
        width: parent.width
        height: 28
        Text {
          x: 10
          anchors.verticalCenter: parent.verticalCenter
          text: root.title
          color: Theme.gray
          font.family: Theme.font
          font.pixelSize: Theme.textSm
          renderType: Text.NativeRendering
        }
        Row {
          anchors.right: parent.right
          anchors.rightMargin: 6
          anchors.verticalCenter: parent.verticalCenter
          spacing: 4
          Repeater {
            model: root.buttons
            Rectangle {
              required property var modelData
              required property int index
              width: bt.implicitWidth + 14
              height: 22
              color: bm.containsMouse || index === root.focusIndex ? Theme.bg3 : Theme.bg1
              border.width: index === root.focusIndex ? 2 : 0
              border.color: Theme.yellowB
              Text {
                id: bt
                anchors.centerIn: parent
                text: modelData.label
                color: Theme.fg4
                font.family: Theme.font
                font.pixelSize: Theme.textXs
                renderType: Text.NativeRendering
              }
              MouseArea {
                id: bm
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: modelData.act()
              }
            }
          }
        }
      }

      Text {
        visible: root.error !== ""
        x: 10
        width: parent.width - 20
        bottomPadding: 4
        text: root.error
        wrapMode: Text.Wrap
        color: Theme.redB
        font.family: Theme.font
        font.pixelSize: Theme.textSm
        renderType: Text.NativeRendering
      }

      Text {
        visible: root.empty !== ""
        x: 10
        topPadding: 4
        bottomPadding: 6
        text: root.empty
        color: Theme.bg4
        font.family: Theme.font
        font.pixelSize: Theme.textSm
        renderType: Text.NativeRendering
      }

      Column {
        id: list
        visible: root.empty === ""
        width: parent.width
      }
    }
  }
}
