// EventRow.qml — an event under the calendar: its time, what it is, how often
// it repeats. On hover (or with the keyboard on it): edit and delete. Delete
// asks first; a repeating one can go for this day only, or altogether.

import QtQuick

Item {
  id: root

  required property var event
  property bool focused: false
  property bool asking: false            // "delete?"
  property int choice: -1                // the answer with keyboard focus
  readonly property bool repeats: event.repeat !== "once"
  readonly property bool hovered: hover.hovered

  signal edit()
  signal ask()
  signal removeDay()
  signal removeAll()

  implicitHeight: Theme.ctl.md

  HoverHandler { id: hover }

  Rectangle {
    anchors.fill: parent
    color: root.hovered || root.focused || root.asking ? Theme.control : Theme.alpha(Theme.control, 0)
    Behavior on color { CAnim {} }
  }
  Rectangle {
    width: Theme.stripe
    height: parent.height
    color: root.asking ? Theme.crit : Theme.hue.clock
    Behavior on color { CAnim {} }
  }
  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.edit()
  }

  Label {
    id: time
    x: Theme.sp.md
    anchors.verticalCenter: parent.verticalCenter
    width: 48
    text: root.event.time || "all day"
    color: root.event.time ? Theme.bright(Theme.hue.clock) : Theme.textLow
    font.pixelSize: root.event.time ? Theme.textMd : Theme.textXs
    font.bold: root.event.time !== ""
  }
  Label {
    anchors { left: time.right; leftMargin: Theme.sp.sm; right: side.left; rightMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
    text: root.event.text
  }

  Item {
    id: side
    anchors { right: parent.right; rightMargin: Theme.sp.xs; verticalCenter: parent.verticalCenter }
    readonly property bool acts: root.hovered || root.focused || root.asking
    width: root.asking ? answers.width : acts ? buttons.width : note.width
    height: Theme.ctl.sm

    Row {
      id: note
      visible: root.repeats && !side.acts
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      rightPadding: Theme.sp.sm
      spacing: Theme.sp.xs
      Icon { glyph: "\u{f0456}"; size: Theme.textSm; color: Theme.textLow; anchors.verticalCenter: parent.verticalCenter }
      Label { text: root.event.repeat; color: Theme.textLow; font.pixelSize: Theme.textXs; anchors.verticalCenter: parent.verticalCenter }
    }
    Row {
      id: buttons
      visible: side.acts && !root.asking
      anchors.right: parent.right
      spacing: Theme.sp.xs
      Button { size: Theme.ctl.sm; raised: true; ghost: true; icon: "\u{f03eb}"; iconSize: Theme.fontSize; onClicked: root.edit() }
      Button { size: Theme.ctl.sm; raised: true; ghost: true; danger: true; icon: "\u{f0a7a}"; iconSize: Theme.fontSize; onClicked: root.ask() }
    }
    Row {
      id: answers
      visible: root.asking
      anchors.right: parent.right
      spacing: Theme.sp.xs
      Button {
        visible: root.repeats
        size: Theme.ctl.sm; padding: Theme.sp.sm; textSize: Theme.textXs
        text: "only this day"
        on: true; hue: Theme.red
        focused: root.choice === 0
        onClicked: root.removeDay()
      }
      Button {
        size: Theme.ctl.sm; padding: Theme.sp.sm; textSize: Theme.textXs
        text: root.repeats ? "all of them" : "delete"
        on: true; hue: Theme.red
        focused: root.choice === 1
        onClicked: root.removeAll()
      }
    }
  }

  FocusRing { shown: root.focused && !root.asking }
}
