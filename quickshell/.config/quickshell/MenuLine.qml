// MenuLine.qml — one result of the menu's search, and one open window in its
// opening view (Menu.qml): an icon, what it is, and on the right a toggle's
// state, the keys it has, and its kind. Emoji come several to a line.
// (The highlight is Menu.qml's: it glides.)

import QtQuick

MouseArea {
  id: line

  property var item: null
  property bool selected: false
  property int pick: 0                  // which emoji
  signal hovered(point scenePos)
  signal picked(int i)
  signal chosen(bool fresh)

  readonly property var emojis: item?.emojis ?? []
  readonly property bool asking: !!item?.key && Menus.confirming === item.key
  readonly property color hue: Menus.hueOf(item)

  hoverEnabled: true
  onPositionChanged: e => line.hovered(mapToItem(null, e.x, e.y))
  onClicked: e => line.chosen((e.modifiers & Qt.ControlModifier) !== 0)

  Rectangle {
    anchors.fill: parent
    color: Theme.controlPressed
    opacity: line.pressed ? 0.5 : 0
    Behavior on opacity { Anim { kind: "hover" } }
  }

  Item {
    id: mark
    x: Theme.sp.md
    width: 22
    height: 22
    anchors.verticalCenter: parent.verticalCenter
    Image {
      anchors.fill: parent
      visible: !!line.item?.image
      source: line.item?.image ?? ""
      sourceSize: Qt.size(96, 96)       // the detailed drawing, not the tiny plain one
      mipmap: true
      asynchronous: true
      fillMode: Image.PreserveAspectFit
      opacity: line.item?.hidden ? 0.5 : 1
    }
    Icon {
      anchors.centerIn: parent
      visible: !line.item?.image
      glyph: line.item?.glyph ?? ""
      color: line.hue
      animateColor: false
    }
  }

  Label {
    visible: line.emojis.length === 0
    anchors { left: mark.right; leftMargin: Theme.sp.md; right: side.left; rightMargin: Theme.sp.md }
    anchors.verticalCenter: parent.verticalCenter
    text: line.asking ? line.item.title + "? Enter again" : line.item?.title ?? ""
    color: line.asking ? Theme.crit : line.selected ? Theme.textHi : Theme.textBody
  }

  Row {
    visible: line.emojis.length > 0
    anchors { left: mark.right; leftMargin: Theme.sp.xs + Theme.sp.xxs }
    height: parent.height
    Repeater {
      model: line.emojis
      Item {
        id: one
        required property var modelData
        required property int index
        width: 32
        height: line.height
        Rectangle {
          anchors.centerIn: parent
          visible: line.selected && one.index === line.pick
          width: 28
          height: 28
          color: Theme.alpha(line.hue, 0.45)
        }
        Text {
          anchors.centerIn: parent
          text: one.modelData.icon
          color: Theme.textBody
          font.pixelSize: 18
        }
        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          onPositionChanged: e => { line.hovered(mapToItem(null, e.x, e.y)); line.picked(one.index) }
          onClicked: { line.picked(one.index); line.chosen(false) }
        }
      }
    }
  }

  Row {
    id: side
    anchors { right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
    spacing: Theme.sp.md
    Chip {
      visible: !!line.item?.state
      text: line.item?.state ?? ""
      textColor: text === "on" ? line.hue : Theme.textBody
      color: line.selected ? Theme.controlHover : Theme.control
    }
    Row {
      visible: (line.item?.keys?.length ?? 0) > 0
      spacing: Theme.sp.xs
      Repeater {
        model: line.item?.keys ?? []
        Chip {
          required property string modelData
          text: modelData
          color: line.selected ? Theme.controlHover : Theme.control
        }
      }
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      visible: text !== ""
      text: line.item?.note ?? ""
      width: Math.min(implicitWidth, line.width / 2)    // a long folder: its start goes
      elide: Text.ElideLeft
      color: line.selected ? Theme.textMid : Theme.textLow
      font.pixelSize: Theme.textSm
    }
  }
}
