// Panel.qml — the notification history, dropping down in the top-right corner.
// Open it from the bell in the bar (or the settings panel, SUPER + M, or
// `qs ipc call notifs panel`). Click outside or press Esc to close.

import QtQuick
import Quickshell

DropPanel {
  id: panel

  name: "notifications"
  cardWidth: Theme.notifWidth + 2 * Theme.sp.md
  cardHeight: header.height + (empty ? nothing.height : list.wanted + Theme.sp.md)
  maxHeight: (screen?.height ?? 1080) * 0.75
  animateHeight: true
  onDismissed: Notifs.panelOpen = false

  readonly property bool empty: Notifs.history.length === 0

  Item {
    id: keys
    anchors.fill: parent
    focus: true
    Keys.onEscapePressed: Notifs.panelOpen = false

    // title · count, do not disturb, clear
    Section {
      id: header
      host: panel
      order: 0
      count: 2
      width: parent.width
      Item {
        width: parent.width
        height: Theme.ctl.md + 2 * Theme.sp.md

        Row {
          x: Theme.sp.lg
          anchors.verticalCenter: parent.verticalCenter
          spacing: Theme.sp.sm
          Label {
            text: "Notifications"
            color: Theme.textHi
            font.pixelSize: Theme.fontSize
            font.bold: true
          }
          Label {
            visible: !panel.empty
            anchors.verticalCenter: parent.verticalCenter
            text: Notifs.history.length
            color: Theme.textLow
          }
        }

        Row {
          anchors.right: parent.right
          anchors.rightMargin: Theme.sp.md
          anchors.verticalCenter: parent.verticalCenter
          spacing: Theme.sp.sm
          Button {
            icon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
            text: "Quiet"
            on: Notifs.dnd
            hue: Theme.hue.dnd
            onClicked: Notifs.toggleDnd()
          }
          Button {
            icon: "\u{f0a7a}"
            text: "Clear"
            enabled: !panel.empty
            onClicked: Notifs.clearAll()
          }
        }
      }
    }

    // nothing there
    Section {
      id: nothing
      host: panel
      order: 1
      count: 2
      y: header.height
      width: parent.width
      Column {
        width: parent.width
        topPadding: Theme.sp.lg
        bottomPadding: Theme.sp.xl + Theme.sp.sm
        spacing: Theme.sp.sm
        opacity: panel.empty ? 1 : 0
        // comes in once the last cards are out of the way
        Behavior on opacity {
          SequentialAnimation {
            PauseAnimation { duration: panel.empty ? Theme.dur.exit + 80 * Theme.motion : 0 }
            Anim {}
          }
        }
        Icon {
          anchors.horizontalCenter: parent.horizontalCenter
          glyph: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
          size: Theme.display
          color: Theme.bg3
        }
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          text: Notifs.dnd ? "Nothing here, and quiet is on" : "All caught up"
          color: Theme.textLow
        }
      }
    }

    ListView {
      id: list
      readonly property real wanted: contentHeight
      x: Theme.sp.md
      y: header.height
      width: Theme.notifWidth
      height: parent.height - y - Theme.sp.md
      opacity: panel.part(1, 2)
      clip: true
      spacing: Theme.sp.sm
      boundsBehavior: Flickable.StopAtBounds

      model: ScriptModel { values: [...Notifs.history] }
      delegate: NotifCard {
        required property var modelData
        notif: modelData
        popup: false
      }

      add: Transition {
        Anim { property: "opacity"; from: 0; to: 1; kind: "list" }
        Anim { property: "x"; from: Theme.sp.xl; to: 0; kind: "enter" }
      }
      // "Clear": one after another, the last one 80 ms after the first
      remove: Transition {
        id: gone
        SequentialAnimation {
          PauseAnimation { duration: Theme.motion * Math.max(0, Math.min(80, 16 * (gone.ViewTransition.index - (gone.ViewTransition.targetIndexes[0] ?? 0)))) }
          ParallelAnimation {
            Anim { property: "x"; to: list.width; kind: "exit" }
            Anim { property: "opacity"; to: 0; kind: "exit" }
          }
        }
      }
      move: Transition { Anim { properties: "y"; kind: "list" } }
      displaced: Transition {
        Anim { property: "y"; kind: "list" }
        Anim { property: "x"; to: 0; kind: "list" }
        Anim { property: "opacity"; to: 1; kind: "list" }
      }
    }
  }
}
