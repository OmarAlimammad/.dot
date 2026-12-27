// ChronoPanel.qml — the timers and the stopwatch, dropping down under the
// clock (state: Chrono.qml). Two tabs; the other one's time shows on its tab.
//
//   timer       type "10", "1:30" or "20 pasta" and Enter, or click a length;
//               then a row for each one (TimerRow.qml)
//   stopwatch   start / pause, lap, reset; the laps, newest first (the
//               fastest in green)
//
// Closed, what's in use shows next to the clock (ChronoBar.qml).
//
// Keyboard: Tab = the other tab.
//   timer       Enter starts what's typed; ↓ ↑ go to the timers and back:
//               Space or Enter = pause, + = a minute more, Del = remove
//   stopwatch   Space or Enter = start / pause, L = lap, R or Del = reset

import QtQuick
import Quickshell

DropPanel {
  id: panel

  name: "timer"
  centered: true
  cardWidth: 358                         // halves, thirds and fifths come out whole
  readonly property int inner: cardWidth - 2 * Theme.sp.lg
  cardHeight: col.implicitHeight + 2 * Theme.sp.lg
  animateHeight: true
  onDismissed: Chrono.open = false

  property string draft: ""
  property bool wrong: false             // Enter on something that isn't a time
  onDraftChanged: wrong = false
  property int at: -1                    // the timer the keyboard is on; -1 = the field

  signal typeHere()
  function toField() { at = -1; if (Chrono.tab === "timer") typeHere(); else rest.forceActiveFocus() }
  function toRow(i) { at = i; rest.forceActiveFocus() }
  function submit() { if (Chrono.start(draft)) draft = ""; else wrong = draft.trim() !== "" }

  Connections {
    target: Chrono
    function onTabChanged() { panel.toField() }
    function onOpenChanged() { if (Chrono.open) panel.toField() }
    function onTimersChanged() {
      if (panel.at >= Chrono.timers.length) { if (Chrono.timers.length > 0) panel.at = Chrono.timers.length - 1; else panel.toField() }
    }
  }

  FocusScope {
    anchors.fill: parent
    focus: true
    Item { id: rest; focus: true }       // has the focus whenever the field doesn't

    Keys.onPressed: e => {
      const k = e.key
      const go = k === Qt.Key_Space || k === Qt.Key_Return || k === Qt.Key_Enter
      const del = k === Qt.Key_Delete || k === Qt.Key_Backspace
      e.accepted = true
      if (k === Qt.Key_Tab || k === Qt.Key_Backtab) {
        Chrono.tab = Chrono.tab === "timer" ? "stopwatch" : "timer"
        return
      }
      if (Chrono.tab === "stopwatch") {
        if (go) { if (!e.isAutoRepeat) Chrono.startStop() }
        else if (k === Qt.Key_L) { if (!e.isAutoRepeat) Chrono.lap() }
        else if (k === Qt.Key_R || del) Chrono.reset()
        else e.accepted = false
        return
      }
      const n = Chrono.timers.length
      const t = Chrono.timers[panel.at]
      if (k === Qt.Key_Down || (t && k === Qt.Key_J)) { if (panel.at < n - 1) panel.toRow(panel.at + 1) }
      else if (k === Qt.Key_Up || (t && k === Qt.Key_K)) { if (panel.at > 0) panel.toRow(panel.at - 1); else panel.toField() }
      else if (!t) e.accepted = false
      else if (go) { if (t.done) Chrono.remove(t.id); else Chrono.pause(t.id) }
      else if (k === Qt.Key_Plus || k === Qt.Key_Equal) Chrono.more(t.id, t.done ? 300000 : 60000)
      else if (del) Chrono.remove(t.id)
      else if (e.text >= "0" && e.text <= "9" && e.text !== "") { panel.draft = e.text; panel.toField() }   // a new one
      else e.accepted = false
    }
    Keys.onEscapePressed: {
      if (panel.at >= 0) panel.toField()
      else Chrono.open = false
    }

    Column {
      id: col
      x: Theme.sp.lg
      y: Theme.sp.lg
      width: panel.inner
      spacing: Theme.sp.md

      // ── the tabs ──────────────────────────────────────────────────────────
      Section {
        host: panel
        order: 0
        count: 2
        width: parent.width
        Row {
          spacing: Theme.sp.sm
          Button {
            width: (panel.inner - Theme.sp.sm) / 2
            icon: "\u{f051f}"
            text: on || !Chrono.lead ? "Timer" : Chrono.down(Chrono.left(Chrono.lead))
            on: Chrono.tab === "timer"
            hue: Theme.hue.timer
            onClicked: Chrono.tab = "timer"
          }
          Button {
            width: (panel.inner - Theme.sp.sm) / 2
            icon: "\u{f051b}"
            text: on || !Chrono.used ? "Stopwatch" : Chrono.up(Chrono.elapsed)
            on: Chrono.tab === "stopwatch"
            hue: Theme.hue.stopwatch
            onClicked: Chrono.tab = "stopwatch"
          }
        }
      }

      Section {
        host: panel
        order: 1
        count: 2
        width: parent.width
        Loader {
          id: body
          width: parent.width
          sourceComponent: Chrono.tab === "timer" ? timerPart : stopwatchPart
          onLoaded: if (panel.reveal.progress === 1) fresh.restart()
          Anim { id: fresh; target: body; property: "opacity"; from: 0; to: 1; kind: "enter" }
        }
      }
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  Component {
    id: timerPart
    Column {
      spacing: Theme.sp.sm

      Item {
        width: parent.width
        height: Theme.ctl.lg
        Field {
          id: field
          anchors { left: parent.left; right: go.left; rightMargin: Theme.sp.sm }
          height: parent.height
          hint: "10  or  1:30  or  20 pasta"
          text: panel.draft
          onEdited: t => panel.draft = t
          onAccepted: panel.submit()
          onCancelled: { if (panel.draft !== "") panel.draft = ""; else Chrono.open = false }
          input.rightPadding: reading.visible ? reading.width + Theme.sp.sm : 0

          Connections {
            target: panel
            function onTypeHere() { field.input.forceActiveFocus() }
            function onDraftChanged() { if (field.text !== panel.draft) field.text = panel.draft }
          }
          Component.onCompleted: input.forceActiveFocus()

          // how it's understood
          Label {
            id: reading
            readonly property var p: Chrono.parse(panel.draft)
            anchors { right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
            visible: panel.wrong || p !== null
            text: panel.wrong ? "a time first" : p ? Chrono.words(p.ms) : ""
            color: panel.wrong ? Theme.crit : Theme.textLow
            font.pixelSize: Theme.textSm
          }
        }
        Button {
          id: go
          anchors.right: parent.right
          size: parent.height
          icon: "\u{f040a}"
          iconColor: Theme.bright(Theme.hue.timer)
          enabled: Chrono.parse(panel.draft) !== null
          onClicked: { panel.submit(); panel.toField() }
        }
      }

      Row {
        spacing: Theme.sp.xs
        Repeater {
          model: [5, 10, 15, 25, 45]
          Button {
            required property int modelData
            width: (panel.inner - 4 * Theme.sp.xs) / 5
            text: modelData + " min"
            padding: 0
            onClicked: Chrono.add(modelData * 60000, "")
          }
        }
      }

      ListView {
        id: list
        readonly property int most: 6
        readonly property int rowH: 56
        width: parent.width
        height: Math.min(count, most) * (rowH + spacing) - spacing
        visible: count > 0
        clip: true
        interactive: count > most
        boundsBehavior: Flickable.StopAtBounds
        spacing: Theme.sp.xs
        // by id: a row stays itself while its timer changes
        model: ScriptModel { values: Chrono.timers.map(t => t.id) }
        currentIndex: panel.at
        highlightFollowsCurrentItem: false
        onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
        delegate: TimerRow {
          required property int modelData
          required property int index
          timerId: modelData
          focused: panel.at === index
          width: list.width
          height: list.rowH
        }
      }
    }
  }

  Component {
    id: stopwatchPart
    Column {
      id: watch
      spacing: Theme.sp.sm

      // its own, faster beat, only while it's looked at
      property real now: Date.now()
      Timer { interval: 40; repeat: true; running: Chrono.running && Chrono.open; onTriggered: watch.now = Date.now() }
      readonly property real shown: Chrono.at(now)

      Item {
        width: parent.width
        height: 72
        Row {
          anchors.centerIn: parent
          Label {
            id: big
            text: Chrono.up(watch.shown)
            color: Chrono.running ? Theme.bright(Theme.hue.stopwatch) : Chrono.used ? Theme.textBody : Theme.textMid
            font.pixelSize: Theme.textHero
            font.bold: true
          }
          Label {
            anchors.baseline: big.baseline
            text: Chrono.hundredths(watch.shown)
            color: Theme.textLow
            font.pixelSize: Theme.textXl
            font.bold: true
          }
        }
      }

      Row {
        spacing: Theme.sp.xs
        Button {
          width: (panel.inner - 2 * Theme.sp.xs) / 3
          icon: Chrono.running ? "\u{f03e4}" : "\u{f040a}"
          text: Chrono.running ? "Pause" : Chrono.used ? "Go on" : "Start"
          on: !Chrono.running
          hue: Theme.hue.stopwatch
          onClicked: Chrono.startStop()
        }
        Button {
          width: (panel.inner - 2 * Theme.sp.xs) / 3
          icon: "\u{f023b}"
          text: "Lap"
          enabled: Chrono.running
          onClicked: Chrono.lap()
        }
        Button {
          width: (panel.inner - 2 * Theme.sp.xs) / 3
          icon: "\u{f0450}"
          text: "Reset"
          enabled: Chrono.used
          onClicked: Chrono.reset()
        }
      }

      Rectangle {
        width: parent.width
        height: laps.height
        visible: laps.count > 0
        radius: Theme.radius
        color: Theme.well
        ListView {
          id: laps
          readonly property int most: 6
          readonly property var took: Chrono.laps.map((x, i) => x - (i > 0 ? Chrono.laps[i - 1] : 0))
          readonly property real best: took.length > 1 ? Math.min(...took) : -1
          width: parent.width
          height: Math.min(count, most) * Theme.ctl.md
          clip: true
          interactive: count > most
          boundsBehavior: Flickable.StopAtBounds
          model: Chrono.laps.length
          delegate: Item {
            id: row
            required property int index
            readonly property int n: Chrono.laps.length - 1 - index      // newest first
            readonly property real took: laps.took[n] ?? 0
            width: laps.width
            height: Theme.ctl.md
            Label {
              x: Theme.sp.md
              anchors.verticalCenter: parent.verticalCenter
              text: "Lap " + (row.n + 1)
              color: Theme.textLow
            }
            Label {
              anchors { right: parent.horizontalCenter; rightMargin: -Theme.sp.xl; verticalCenter: parent.verticalCenter }
              text: Chrono.up(row.took) + Chrono.hundredths(row.took)
              color: row.took === laps.best ? Theme.ok : Theme.textBody
              font.bold: true
            }
            Label {
              anchors { right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
              text: Chrono.up(Chrono.laps[row.n] ?? 0) + Chrono.hundredths(Chrono.laps[row.n] ?? 0)
              color: Theme.textLow
            }
          }
        }
      }
    }
  }
}
