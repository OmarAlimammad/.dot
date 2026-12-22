// MenuRow.qml — one row of a menu list: icon or picture, title, a dim second
// part, and on the right key chips (keybinds) or a word. (The highlight of
// the selected one is Menu.qml's: it glides.) A row with an `action`
// (clipboard: to templates, templates: delete) shows it on the right while
// it's selected; clicking it does it.

import QtQuick

Item {
  id: row

  required property var item
  property bool selected: false
  signal hovered(point scenePos)
  signal chosen()
  signal acted()

  readonly property bool tall: height > Theme.ctl.lg

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    onPositionChanged: e => row.hovered(mapToItem(null, e.x, e.y))
    onClicked: row.chosen()
    Rectangle {
      anchors.fill: parent
      color: Theme.controlPressed
      opacity: mouse.pressed ? 1 : 0
      Behavior on opacity { Anim { kind: "hover" } }
    }
  }

  // icon: a picture (app icon, clipboard image) or a glyph
  Item {
    id: iconBox
    x: Theme.sp.md
    width: row.item.image ? (row.tall ? 56 : Theme.ctl.sm) : row.item.icon ? Theme.iconLg : 0
    height: parent.height

    Image {
      visible: !!row.item.image
      anchors.centerIn: parent
      width: parent.width
      height: row.tall ? row.height - Theme.sp.sm : Theme.ctl.sm
      source: row.item.image ?? ""
      sourceSize: Qt.size(width * 2, height * 2)
      fillMode: Image.PreserveAspectFit
      asynchronous: true
    }
    Icon {
      visible: !row.item.image && !!row.item.icon
      anchors.centerIn: parent
      glyph: row.item.icon ?? ""
      color: row.selected ? Theme.accent : Theme.textMid
    }
  }

  // title · sub
  Row {
    anchors { left: iconBox.right; leftMargin: iconBox.width > 0 ? Theme.sp.md : 0; right: rightSide.left; rightMargin: Theme.sp.md }
    anchors.verticalCenter: parent.verticalCenter
    spacing: Theme.sp.md
    clip: true

    Label {
      id: titleText
      width: Math.min(implicitWidth, parent.width)
      text: row.item.title
      color: row.selected ? Theme.textHi : Theme.textBody
      font.pixelSize: Theme.fontSize
      font.bold: row.selected
    }
    Label {
      visible: text !== ""
      width: Math.max(0, parent.width - titleText.width - parent.spacing)
      text: row.item.sub ?? ""
      color: row.selected ? Theme.textMid : Theme.textLow
      font.pixelSize: Theme.textSm
      anchors.baseline: titleText.baseline
    }
  }

  // right side
  Row {
    id: rightSide
    anchors { right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
    spacing: Theme.sp.xs

    // the selected row's second action: "to templates  Ctrl T"
    Row {
      id: actionRow
      visible: row.selected && !!row.item.action
      anchors.verticalCenter: parent.verticalCenter
      spacing: Theme.sp.xs
      readonly property color tint: row.item.action?.danger ? Theme.crit : Theme.accent
      Label {
        rightPadding: Theme.sp.xs
        text: row.item.action?.label ?? ""
        color: actionMouse.containsMouse ? actionRow.tint : Theme.textMid
        font.pixelSize: Theme.textXs
        font.bold: true
        anchors.verticalCenter: parent.verticalCenter
        Behavior on color { CAnim {} }
      }
      Repeater {
        model: row.item.action?.keys ?? []
        Chip {
          required property string modelData
          text: modelData
          color: Theme.controlPressed
          textColor: actionMouse.containsMouse ? actionRow.tint : Theme.textBody
        }
      }
    }

    // keybinds: one chip per key
    Repeater {
      model: row.item.keys ?? []
      Chip {
        required property string modelData
        text: modelData
        color: row.selected ? Theme.controlPressed : Theme.control
      }
    }
  }

  // over the row's own MouseArea: a click on the action does the action
  MouseArea {
    id: actionMouse
    visible: actionRow.visible
    x: rightSide.x + actionRow.x - Theme.sp.sm
    width: actionRow.width + 2 * Theme.sp.sm
    height: parent.height
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: row.acted()
  }
}
