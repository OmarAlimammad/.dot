// SearchRow.qml — one row of the menu (Search.qml): what it is, and a gray word
// on the right (where it is, on / off, its keys) or an arrow, if it opens a
// list. A timer has its time there, and a × to remove it. Only apps and windows
// have a picture; in a list with one, all the names stand to the right of it.
// Emoji come several to a line. In the clipboard a picture or a colour comes
// before the text, and nothing after it.

import QtQuick

MouseArea {
  id: row

  property var item: null
  property bool selected: false
  property bool small: false            // the clipboard's and the templates' list
  property bool pictured: false         // there's an app or a window in the list
  property int pick: 0                  // which emoji
  property int number: 0                // Ctrl is held: Ctrl + this opens it
  signal hovered(point scenePos)
  signal picked(int i)
  signal chosen(bool fresh)

  readonly property var emojis: item?.emojis ?? []
  readonly property bool asking: !!item?.key && Menus.confirming === item.key
  readonly property color hue: Menus.hueOf(item)

  visible: item !== null
  hoverEnabled: true
  onPositionChanged: e => row.hovered(mapToItem(null, e.x, e.y))
  onClicked: e => row.chosen((e.modifiers & Qt.ControlModifier) !== 0)

  Rectangle {
    anchors.fill: parent
    visible: row.selected
    color: row.asking ? Theme.alpha(Theme.crit, 0.18) : row.pressed ? Theme.bg2 : Theme.bg1
  }

  Item {
    id: mark
    readonly property bool there: row.small ? !!row.item?.picture || !!row.item?.swatch : row.pictured
    visible: there
    x: Theme.sp.md
    width: !there ? 0 : !row.small ? 24 : row.item.picture ? 56 : 16
    height: row.small && row.item?.swatch ? 16 : row.small ? 32 : 24
    anchors.verticalCenter: parent.verticalCenter
    Rectangle {
      anchors.fill: parent
      visible: row.small
      color: row.item?.swatch ? row.item.swatch : Theme.well
    }
    Image {
      anchors.fill: parent
      visible: !!row.item?.image
      source: row.item?.image ?? ""
      sourceSize: row.small ? undefined : Qt.size(96, 96)      // the detailed drawing, not the tiny plain one
      mipmap: true
      asynchronous: row.small
      fillMode: row.small ? Image.PreserveAspectCrop : Image.PreserveAspectFit
    }
  }

  Label {
    visible: row.emojis.length === 0
    anchors { left: mark.right; leftMargin: mark.there ? 14 : 0; right: note.left; rightMargin: Theme.sp.md }
    anchors.verticalCenter: parent.verticalCenter
    text: row.asking ? (row.item.ask ?? row.item.title) + "? Enter again" : (row.item?.title ?? "") + (row.item?.folder ? "/" : "")
    color: row.asking ? Theme.crit : row.selected ? Theme.textHi : Theme.textBody
    font.pixelSize: row.small ? Theme.textMd : 15
  }

  Row {
    visible: row.emojis.length > 0
    anchors { left: mark.right; leftMargin: (mark.there ? 14 : 0) - 9 }      // the emoji under the names
    height: parent.height
    Repeater {
      model: row.emojis
      Item {
        id: one
        required property var modelData
        required property int index
        width: 36
        height: row.height
        Rectangle {
          anchors.centerIn: parent
          visible: row.selected && one.index === row.pick
          width: 30
          height: 30
          color: Theme.bg3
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
          onPositionChanged: e => { row.hovered(mapToItem(null, e.x, e.y)); row.picked(one.index) }
          onClicked: { row.picked(one.index); row.chosen(false) }
        }
      }
    }
  }

  readonly property bool timer: !!item?.timer && Menus.scope === "timer"
  Label {
    id: note
    anchors { right: parent.right; rightMargin: row.timer ? cross.width : Theme.sp.md; verticalCenter: parent.verticalCenter }
    text: row.number > 0 ? row.number
        : row.small ? ""
        : row.emojis.length > 0 ? ""
        : row.item?.door ? "›"
        : row.item?.live ? row.item.live()
        : row.item?.note ?? ""
    width: Math.min(implicitWidth, row.width / 2)      // a long folder: its start goes
    elide: Text.ElideLeft
    color: row.number > 0 ? Theme.accent : row.item?.late ? Theme.crit : row.item?.on ? row.hue : row.selected ? Theme.textMid : Theme.textLow
    font.pixelSize: row.number > 0 ? Theme.textSm : row.item?.door ? 16 : row.item?.live ? 15 : Theme.textSm
  }

  MouseArea {
    id: cross
    visible: row.timer
    anchors.right: parent.right
    width: 40
    height: parent.height
    hoverEnabled: true
    onPositionChanged: e => row.hovered(mapToItem(null, e.x, e.y))
    onClicked: row.item.remove()
    Icon {
      anchors.centerIn: parent
      glyph: "\u{f0156}"
      size: 14
      color: cross.containsMouse ? Theme.crit : row.selected ? Theme.textMid : Theme.textOff
      animateColor: false
    }
  }
}
