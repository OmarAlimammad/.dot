// SettingsRow.qml — a line in one of the settings panel's unfolded lists (Wi-Fi
// networks, Bluetooth devices, audio outputs and inputs): icon, name, a grey note on the
// right, and on hover an optional small action button ("forget", …).

import QtQuick

Item {
  id: root

  property string icon: ""
  property string title: ""
  property string note: ""
  property string noteIcon: ""         // a glyph instead of the note
  property bool active: false          // the connected one / the default output
  property color hue: Theme.accentDim
  property string action: ""           // the hover button's word
  property bool dim: false
  property bool focused: false         // keyboard focus on the row
  property bool actionFocused: false   // … on its action button

  signal clicked()
  signal actionClicked()

  readonly property bool hovered: mouse.containsMouse || act.hovered
  // the action button shows on hover, and while the keyboard is on the row
  readonly property bool showAction: action !== "" && (hovered || focused || actionFocused)

  width: parent?.width ?? 0
  implicitHeight: Theme.ctl.md

  Rectangle {
    anchors.fill: parent
    color: root.focused || root.actionFocused || mouse.pressed ? Theme.bg1
         : root.hovered ? Theme.alpha(Theme.bg1, 0.6)
         : Theme.alpha(Theme.bg1, 0)
    Behavior on color { CAnim {} }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  Icon {
    id: iconText
    x: Theme.sp.md + Math.round((24 - width) / 2)      // under the row's own icon
    anchors.verticalCenter: parent.verticalCenter
    glyph: root.icon
    color: root.active ? Theme.bright(root.hue) : Theme.textMid
  }

  Label {
    anchors.left: parent.left
    anchors.leftMargin: 50
    anchors.right: right.left
    anchors.rightMargin: Theme.sp.sm
    anchors.verticalCenter: parent.verticalCenter
    text: root.title
    color: root.active ? Theme.textHi : root.dim ? Theme.textLow : Theme.textBody
    font.bold: root.active
  }

  Item {
    id: right
    anchors.right: parent.right
    anchors.rightMargin: Theme.sp.md
    height: parent.height
    width: root.showAction ? act.width : root.noteIcon !== "" ? noteGlyph.width : noteText.implicitWidth

    Label {
      id: noteText
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: root.note
      color: root.active ? Theme.bright(root.hue) : Theme.textLow
      font.pixelSize: Theme.textSm
      opacity: root.showAction || root.noteIcon !== "" ? 0 : 1
      Behavior on opacity { Anim { kind: "hover" } }
    }
    Icon {
      id: noteGlyph
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: root.noteIcon !== "" && !root.showAction
      glyph: root.noteIcon
      size: Theme.fontSize
      color: root.active ? Theme.bright(root.hue) : Theme.textLow
    }
    Button {
      id: act
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      raised: true
      size: Theme.ctl.sm
      padding: Theme.sp.sm
      text: root.action
      textSize: Theme.textXs
      focused: root.actionFocused
      opacity: root.showAction ? 1 : 0
      visible: root.action !== "" && opacity > 0
      onClicked: root.actionClicked()
    }
  }
}
