// NotifGroup.qml — the heading over an app's notifications in the history
// (Panel.qml), when there are several: click = show all of them / only the
// newest, × = dismiss them all.

import QtQuick

Item {
  id: root

  required property string app
  property bool unfolded: false
  readonly property int count: Notifs.of(app).length
  property int last: 2                  // what it says while it leaves
  onCountChanged: if (count > 1) last = count
  Component.onCompleted: if (count > 1) last = count

  signal toggled()

  implicitHeight: Theme.ctl.md

  Rectangle {
    anchors.fill: parent
    color: mouse.pressed ? Theme.controlHover : mouse.containsMouse ? Theme.control : Theme.alpha(Theme.control, 0)
    Behavior on color { CAnim {} }
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled()
  }

  Row {
    x: Theme.sp.md                      // over the rows' pictures
    anchors.verticalCenter: parent.verticalCenter
    spacing: Theme.sp.sm
    Label {
      anchors.verticalCenter: parent.verticalCenter
      width: Math.min(implicitWidth, root.width - 130)
      text: root.app || "notification"
      color: Theme.textMid
      font.pixelSize: Theme.textSm
      font.bold: true
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: root.unfolded ? root.last : root.last - 1 + " more"
      color: Theme.textLow
      font.pixelSize: Theme.textSm
    }
    Chevron { anchors.verticalCenter: parent.verticalCenter; up: root.unfolded }
  }
  Button {
    anchors { right: parent.right; rightMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
    size: Theme.ctl.sm
    ghost: true
    raised: true
    danger: true
    icon: "\u{f0156}"
    onClicked: Notifs.clearApp(root.app)
  }
}
