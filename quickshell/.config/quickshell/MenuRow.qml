// MenuRow.qml — one row of a menu list: icon or picture, title, a dim second
// part, and on the right key chips (keybinds) or a word. The selected row is
// bg2 with a yellow bar on the left. A row with an `action` (clipboard: to
// templates, templates: delete) shows it on the right while it's selected;
// clicking it does it.

import QtQuick

Rectangle {
  id: row

  required property var item
  property bool selected: false
  signal hovered(point scenePos)
  signal chosen()
  signal acted()

  readonly property bool danger: false
  readonly property string title: item.title
  readonly property string sub: item.sub ?? ""

  readonly property color accent: danger ? Theme.redB : Theme.yellow
  color: selected ? Theme.bg2 : "transparent"

  Rectangle {
    visible: row.selected
    width: 3
    height: parent.height
    color: row.accent
  }

  // icon: a picture (app icon, clipboard image) or a glyph
  Item {
    id: iconBox
    x: 14
    width: row.item.image ? (row.height > 42 ? 56 : 24) : (row.item.icon ? 20 : 0)
    height: parent.height

    Image {
      visible: !!row.item.image
      anchors.centerIn: parent
      width: parent.width
      height: row.height > 42 ? row.height - 10 : 24
      source: row.item.image ?? ""
      sourceSize: Qt.size(width * 2, height * 2)
      fillMode: Image.PreserveAspectFit
      asynchronous: true
    }
    Text {
      visible: !row.item.image && !!row.item.icon
      anchors.centerIn: parent
      text: row.item.icon ?? ""
      color: row.danger ? Theme.redB : row.item.on ? Theme.yellowB : Theme.fg4
      font.family: Theme.font
      font.pixelSize: Theme.iconSm
      renderType: Text.NativeRendering
    }
  }

  // title · sub
  Row {
    anchors { left: iconBox.right; leftMargin: iconBox.width > 0 ? 12 : 0; right: rightSide.left; rightMargin: 10 }
    anchors.verticalCenter: parent.verticalCenter
    spacing: 10
    clip: true

    Text {
      id: titleText
      width: Math.min(implicitWidth, parent.width)
      text: row.title
      textFormat: Text.PlainText
      color: row.danger ? Theme.redB : row.selected ? Theme.fg0 : Theme.fg1
      elide: Text.ElideRight
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
      font.bold: row.selected || row.danger
      renderType: Text.NativeRendering
    }
    Text {
      visible: row.sub !== ""
      width: Math.max(0, parent.width - titleText.width - parent.spacing)
      text: row.sub
      textFormat: Text.PlainText
      color: Theme.gray
      elide: Text.ElideRight
      font.family: Theme.font
      font.pixelSize: Theme.textSm
      anchors.baseline: titleText.baseline
      renderType: Text.NativeRendering
    }
  }

  // right side
  Row {
    id: rightSide
    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
    spacing: 4

    // the selected row's second action: "to templates  Ctrl T"
    Row {
      id: actionRow
      visible: row.selected && !!row.item.action
      anchors.verticalCenter: parent.verticalCenter
      spacing: 4
      readonly property color tint: row.item.action?.danger ? Theme.redB : Theme.aquaB
      Text {
        rightPadding: 4
        text: row.item.action?.label ?? ""
        color: actionMouse.containsMouse ? actionRow.tint : Theme.gray
        font.family: Theme.font
        font.pixelSize: Theme.textXs
        font.bold: true
        anchors.verticalCenter: parent.verticalCenter
        renderType: Text.NativeRendering
      }
      Repeater {
        model: row.item.action?.keys ?? []
        Rectangle {
          required property string modelData
          width: actionChip.implicitWidth + 12
          height: 20
          color: Theme.bg3
          Text {
            id: actionChip
            anchors.centerIn: parent
            text: modelData
            color: actionMouse.containsMouse ? actionRow.tint : Theme.fg1
            font.family: Theme.font
            font.pixelSize: Theme.textXs
            font.bold: true
            renderType: Text.NativeRendering
          }
        }
      }
    }

    // toggles: on / off
    Rectangle {
      visible: row.item.on !== undefined
      width: 38; height: 20
      color: row.item.on ? Qt.rgba(250 / 255, 189 / 255, 47 / 255, 0.2) : Theme.bg1
      Behavior on color { ColorAnimation { duration: 150 } }
      Text {
        anchors.centerIn: parent
        text: row.item.on ? "on" : "off"
        color: row.item.on ? Theme.yellowB : Theme.bg4
        font.family: Theme.font
        font.pixelSize: Theme.textXs
        font.bold: true
        renderType: Text.NativeRendering
      }
    }

    // a word (the layout)
    Text {
      visible: !!row.item.right
      text: row.item.right ?? ""
      color: Theme.aquaB
      font.family: Theme.font
      font.pixelSize: Theme.textSm
      font.bold: true
      anchors.verticalCenter: parent.verticalCenter
      renderType: Text.NativeRendering
    }

    // keybinds: one chip per key
    Repeater {
      model: row.item.keys ?? []
      Rectangle {
        required property string modelData
        width: chip.implicitWidth + 12
        height: 20
        color: row.selected ? Theme.bg3 : Theme.bg1
        Text {
          id: chip
          anchors.centerIn: parent
          text: modelData
          color: Theme.fg1
          font.family: Theme.font
          font.pixelSize: Theme.textXs
          font.bold: true
          renderType: Text.NativeRendering
        }
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    onPositionChanged: e => row.hovered(mapToItem(null, e.x, e.y))
    onClicked: row.chosen()
  }

  // over the row's own MouseArea: a click on the action does the action
  MouseArea {
    id: actionMouse
    visible: actionRow.visible
    x: rightSide.x + actionRow.x - 6
    width: actionRow.width + 12
    height: parent.height
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: row.acted()
  }
}
