// Fold.qml — a list that unfolds under its tile or slider in the settings
// panel: a small header (title, buttons), an error or empty line, and the rows
// (the children). Slides open and closed, sunk a shade into the card.

import QtQuick

Item {
  id: root

  property bool open: false
  property string title: ""
  property var buttons: []             // [{ icon, label, act }]
  property string error: ""
  property string empty: ""            // shown instead of the rows when set
  property bool keepRows: false        // … above them, rather
  property int gap: Theme.sp.md        // space above it, part of the slide
  property int focusIndex: -1          // the header button with keyboard focus
  default property alias rows: list.data

  width: parent?.width ?? 0
  height: open ? body.implicitHeight + gap : 0
  visible: height > 0
  clip: true
  // the contents keep their size, only the window onto them opens
  Behavior on height { Anim { kind: root.open ? "enter" : "exit" } }

  Rectangle {
    id: body
    y: root.gap
    width: parent.width
    implicitHeight: inner.implicitHeight + 2 * Theme.sp.xs
    height: implicitHeight
    radius: Theme.radius
    color: Theme.well
    opacity: root.open ? 1 : 0
    Behavior on opacity { Anim {} }

    Column {
      id: inner
      y: Theme.sp.xs
      width: parent.width

      Item {
        width: parent.width
        height: Theme.ctl.md
        Label {
          x: Theme.sp.md
          anchors.verticalCenter: parent.verticalCenter
          text: root.title
          color: Theme.textLow
          font.pixelSize: Theme.textSm
        }
        Row {
          anchors.right: parent.right
          anchors.rightMargin: Theme.sp.xs
          anchors.verticalCenter: parent.verticalCenter
          spacing: Theme.sp.xs
          Repeater {
            model: root.buttons
            Button {
              required property var modelData
              required property int index
              size: Theme.ctl.sm
              padding: Theme.sp.sm
              icon: modelData.icon ?? ""
              iconSize: Theme.textMd
              text: modelData.label
              textSize: Theme.textXs
              bold: false
              focused: index === root.focusIndex
              onClicked: modelData.act()
            }
          }
        }
      }

      Label {
        visible: root.error !== ""
        x: Theme.sp.md
        width: parent.width - 2 * Theme.sp.md
        bottomPadding: Theme.sp.xs
        text: root.error
        wrapMode: Text.Wrap
        color: Theme.crit
        font.pixelSize: Theme.textSm
      }

      Label {
        visible: root.empty !== ""
        x: Theme.sp.md
        width: parent.width - 2 * Theme.sp.md
        topPadding: Theme.sp.xs
        bottomPadding: Theme.sp.sm
        text: root.empty
        color: Theme.textLow
        font.pixelSize: Theme.textSm
      }

      Column {
        id: list
        visible: root.empty === "" || root.keepRows
        width: parent.width
      }
    }
  }
}
