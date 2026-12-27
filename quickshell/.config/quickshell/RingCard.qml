// RingCard.qml — "time's up": which timer, five minutes more, or stop. Under
// the bar's clock (TimerRing.qml), or on the lock screen (LockSurface.qml).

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

  Icon {
    id: glass
    x: Theme.sp.lg
    anchors.verticalCenter: parent.verticalCenter
    glyph: "\u{f051f}"
    size: Theme.display
    color: Theme.bright(Theme.hue.timer)
    SequentialAnimation on opacity {
      running: Chrono.loud && root.visible && Theme.motion > 0
      loops: Animation.Infinite
      NumberAnimation { to: 0.3; duration: Theme.dur.breath; easing.type: Easing.InOutSine }
      NumberAnimation { to: 1; duration: Theme.dur.breath; easing.type: Easing.InOutSine }
      onRunningChanged: if (!running) glass.opacity = 1
    }
  }

  Column {
    anchors { left: glass.right; leftMargin: Theme.sp.md; right: buttons.left; rightMargin: Theme.sp.sm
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
