// Button.qml — the one button: an icon, a word, or both.
//
//   rest      filled: bg1          ghost: nothing
//   hover     bg2                  bg2
//   pressed   bg3, content 96%     bg3
//   on        the hue at 22% behind, icon and text in the bright hue
//   disabled  40% opacity, no hover (enabled: false)
//   focused   the accent ring (keyboard)
//   danger    red text on hover / when on
//   raised    one shade up, for a button on a control-coloured surface

import QtQuick

Item {
  id: root

  property string icon: ""
  property string text: ""
  property bool on: false
  property bool focused: false
  property bool ghost: false
  property bool danger: false
  property bool raised: false
  property bool bold: true
  property color hue: Theme.accentDim            // the "on" colour
  property color iconColor: on ? Theme.bright(hue) : danger && hovered ? Theme.crit : Theme.textMid
  property color textColor: on ? Theme.bright(hue) : danger && hovered ? Theme.crit : Theme.textBody
  property int size: Theme.ctl.md                // the height
  property int iconSize: Theme.iconSm
  property int textSize: Theme.textSm
  property int padding: text !== "" ? Theme.sp.md : 0
  property int cursor: Qt.PointingHandCursor

  readonly property bool hovered: mouse.containsMouse && enabled
  readonly property bool pressed: mouse.pressed && enabled

  signal clicked()
  signal rightClicked()

  implicitHeight: size
  implicitWidth: Math.max(size, row.implicitWidth + 2 * padding)
  opacity: enabled ? 1 : Theme.disabled
  Behavior on opacity { Anim { kind: "hover" } }

  Rectangle {
    anchors.fill: parent
    radius: Theme.radius
    color: root.on ? Theme.onFill(root.hue, root.hovered, root.pressed)
         : root.pressed ? (root.raised ? Theme.raisedPressed : Theme.controlPressed)
         : root.hovered ? (root.raised ? Theme.raisedHover : Theme.controlHover)
         : root.ghost ? Theme.alpha(root.raised ? Theme.raised : Theme.control, 0)
         : root.raised ? Theme.raised : Theme.control
    Behavior on color { CAnim {} }
  }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Theme.sp.sm
    scale: root.pressed ? 0.96 : 1
    Behavior on scale { Anim { kind: "hover" } }
    layer.enabled: scale !== 1          // native text doesn't scale cleanly
    layer.smooth: true

    Icon {
      visible: root.icon !== ""
      anchors.verticalCenter: parent.verticalCenter
      glyph: root.icon
      size: root.iconSize
      color: root.iconColor
    }
    Label {
      visible: root.text !== ""
      anchors.verticalCenter: parent.verticalCenter
      text: root.text
      color: root.textColor
      font.pixelSize: root.textSize
      font.bold: root.bold
      Behavior on color { CAnim {} }
    }
  }

  FocusRing { shown: root.focused }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: root.enabled ? root.cursor : Qt.ArrowCursor
    onClicked: e => e.button === Qt.RightButton ? root.rightClicked() : root.clicked()
  }
}
