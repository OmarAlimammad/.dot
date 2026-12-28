// Panel.qml — the notification history, dropping down in the top-right corner.
// Open it from the bell in the bar (or the settings panel, the menu, or
// `qs ipc call notifs panel`). Click outside or press Esc to close.
// Several from one app share a heading (NotifGroup.qml) and show only the
// newest until you click it. Flat rows, like the menu's: no boxes in the box.

import QtQuick
import Quickshell

DropPanel {
  id: panel

  name: "notifications"
  cardWidth: Theme.notifWidth + 2 * Theme.sp.md
  cardHeight: header.height + (empty ? nothing.height : list.wanted + Theme.sp.sm)
  maxHeight: (screen?.height ?? 1080) * 0.75
  animateHeight: true
  onDismissed: Notifs.panelOpen = false

  readonly property bool empty: Notifs.history.length === 0

  // the rows: a notification, or "<app>" for a heading
  property var unfolded: []              // apps
  function unfold(app) { unfolded = unfolded.includes(app) ? unfolded.filter(a => a !== app) : unfolded.concat([app]) }
  readonly property var rows: {
    const out = []
    for (const g of Notifs.groups) {
      if (g.items.length > 1) out.push(g.app)
      out.push(...(g.items.length > 1 && !unfolded.includes(g.app) ? g.items.slice(0, 1) : g.items))
    }
    return out
  }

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
          x: Theme.sp.sm + Theme.sp.md        // over the rows' pictures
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
          anchors.rightMargin: Theme.sp.sm
          anchors.verticalCenter: parent.verticalCenter
          Button {
            ghost: true
            textColor: on ? Theme.bright(hue) : hovered ? Theme.textHi : Theme.textMid
            text: "Quiet"
            on: Notifs.dnd
            hue: Theme.hue.dnd
            onClicked: Notifs.toggleDnd()
          }
          Button {
            ghost: true
            textColor: hovered ? Theme.textHi : Theme.textMid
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
      x: Theme.sp.sm
      y: header.height
      width: parent.width - 2 * x
      height: parent.height - y - Theme.sp.sm
      opacity: panel.part(1, 2)
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      model: ScriptModel { values: panel.rows }
      delegate: Loader {
        id: row
        required property var modelData
        width: list.width
        sourceComponent: typeof modelData === "string" ? heading : one
        Component {
          id: heading
          NotifGroup {
            app: row.modelData
            unfolded: panel.unfolded.includes(app)
            onToggled: panel.unfold(app)
          }
        }
        Component {
          id: one
          NotifCard { notif: row.modelData; popup: false; grouped: Notifs.of(row.modelData?.appName).length > 1 }
        }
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
