// RingCard.qml — "time's up": which timer, five minutes more, or stop. Under
// the bar's clock (TimerRing.qml); the lock screen says it in a line (LockSurface.qml).

import QtQuick

Card {
  id: root

  // the last one stays on it while it leaves
  property var t: null
  readonly property var ringing: Chrono.ringing
  onRingingChanged: if (ringing) t = ringing
  Component.onCompleted: if (ringing) t = ringing

  implicitWidth: Theme.notifWidth
  implicitHeight: 64
  border.color: Theme.hue.timer

  Column {
    anchors { left: parent.left; leftMargin: Theme.sp.lg; right: buttons.left; rightMargin: Theme.sp.sm
              verticalCenter: parent.verticalCenter }
    spacing: Theme.sp.xxs
    Label {
      width: parent.width
      text: root.t?.name || "Time's up"
      color: Theme.textHi
      font.pixelSize: Theme.fontSize
      font.bold: true
    }
    Label {
      width: parent.width
      text: !root.t ? "" : (root.t.name ? "time's up · " : "") + Chrono.words(root.t.total)
          // it ended while the laptop slept
          + (root.t.done - root.t.end > 60000 ? " · at " + Qt.formatTime(new Date(root.t.end), "HH:mm") : "")
      color: Theme.textMid
      font.pixelSize: Theme.textSm
    }
  }

  Row {
    id: buttons
    anchors { right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
    spacing: Theme.sp.xs
    Button { text: "+5 min"; padding: Theme.sp.sm; onClicked: if (root.ringing) Chrono.more(root.ringing.id, 300000) }
    Button { text: "Stop"; on: true; hue: Theme.hue.timer; onClicked: if (root.ringing) Chrono.remove(root.ringing.id) }
  }
}
