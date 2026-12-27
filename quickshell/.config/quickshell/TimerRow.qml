// TimerRow.qml — one timer in the panel (ChronoPanel.qml): what's left, its
// name and when it ends; pause, a minute more, ×. The line along the bottom
// is what's left of it. When the time is up: five minutes more, or stop.

import QtQuick

Rectangle {
  id: root

  required property int timerId
  property bool focused: false

  readonly property var t: Chrono.find(timerId)
  readonly property bool done: (t?.done ?? 0) > 0
  readonly property bool goes: t !== null && Chrono.goes(t)
  readonly property real remains: t ? Chrono.left(t) : 0

  implicitHeight: 56
  radius: Theme.radius
  color: done ? Theme.onFill(Theme.hue.timer, false, false) : Theme.control
  Behavior on color { CAnim {} }

  Column {
    anchors { left: parent.left; leftMargin: Theme.sp.md; right: buttons.left; rightMargin: Theme.sp.sm
              verticalCenter: parent.verticalCenter }
    Label {
      text: Chrono.down(root.remains)
      color: root.goes || root.done ? Theme.bright(Theme.hue.timer) : Theme.textMid
      font.pixelSize: Theme.textXl
      font.bold: true
    }
    Label {
      width: parent.width
      text: {
        const t = root.t
        if (!t) return ""
        const what = t.name || Chrono.words(t.total)
        return what + (root.done ? " · time's up" : root.goes ? " · ends " + Qt.formatTime(new Date(t.end), "HH:mm") : " · paused")
      }
      color: Theme.textLow
      font.pixelSize: Theme.textSm
    }
  }

  Row {
    id: buttons
    anchors { right: parent.right; rightMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
    spacing: Theme.sp.xs
    Button {
      visible: !root.done
      raised: true
      icon: root.goes ? "\u{f03e4}" : "\u{f040a}"
      onClicked: Chrono.pause(root.timerId)
    }
    Button {
      raised: true
      padding: Theme.sp.sm
      text: root.done ? "+5 min" : "+1"
      onClicked: Chrono.more(root.timerId, root.done ? 300000 : 60000)
    }
    Button {
      visible: !root.done
      raised: true
      danger: true
      icon: "\u{f0156}"
      onClicked: Chrono.remove(root.timerId)
    }
    Button {
      visible: root.done
      on: true
      hue: Theme.hue.timer
      text: "Stop"
      onClicked: Chrono.remove(root.timerId)
    }
  }

  Rectangle {
    anchors.bottom: parent.bottom
    width: root.t ? Math.round(parent.width * Math.min(1, root.remains / root.t.total)) : 0
    height: Theme.line
    color: root.goes ? Theme.hue.timer : Theme.textOff
  }

  FocusRing { shown: root.focused }
}
