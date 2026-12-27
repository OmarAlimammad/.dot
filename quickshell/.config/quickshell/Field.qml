// Field.qml — a one-line text box in the settings panel (joining a hidden
// Wi-Fi network). Enter = accepted, Esc = cancelled.

import QtQuick

Rectangle {
  id: root

  property alias text: input.text
  property alias input: input           // for the focus, and the Tab order
  property string hint: ""
  property bool secret: false
  property int maximumLength: 63

  signal edited(string text)
  signal accepted()
  signal cancelled()

  implicitHeight: Theme.ctl.md
  radius: Theme.radius
  color: Theme.control
  FocusRing { shown: input.activeFocus }

  TextInput {
    id: input
    anchors.fill: parent
    anchors.leftMargin: Theme.sp.md
    anchors.rightMargin: Theme.sp.md
    verticalAlignment: TextInput.AlignVCenter
    echoMode: root.secret ? TextInput.Password : TextInput.Normal
    maximumLength: root.maximumLength
    color: Theme.textBody
    font.family: Theme.font
    font.pixelSize: Theme.textMd
    clip: true
    onTextEdited: root.edited(text)
    // (onAccepted would let the key through to the panel's own Enter as well)
    Keys.onReturnPressed: root.accepted()
    Keys.onEnterPressed: root.accepted()
    Keys.onEscapePressed: root.cancelled()
  }
  Label {
    visible: input.text === ""
    x: Theme.sp.md
    anchors.verticalCenter: parent.verticalCenter
    text: root.hint
    color: Theme.textOff
  }
}
