// CalendarPanel.qml — the calendar, dropping down under the clock (state and
// events: Cal.qml):
//
//   󰃭 December 2026            ‹  ›  today  year
//     3 events this month       (over a day: how far away it is)
//   the month                   a dot per event; the outline glides to the chosen day
//   the chosen day         󰐕   its events; 󰐕 opens the field that adds one:
//                               "15:00 dentist", without a time it's all day;
//                               once | weekly | monthly | yearly under it
//   … or the year               twelve small months; click one to open it
//
// Mouse: wheel = month (or year), right-click = month / year view,
// middle-click = today. Click an event to edit it.
//
// Keyboard: arrows (h j k l) move by day and week, PgUp / PgDn by month, T or
// Home = today, Y = the year. Enter = add an event there. Tab walks through the
// day's events (Enter edits, Del deletes) to the field; in the field, Tab picks
// how often it repeats. Esc steps back, then closes.

import QtQuick
import Quickshell
import "calendar.js" as C

DropPanel {
  id: panel

  name: "calendar"
  centered: true
  readonly property int cellW: 49
  readonly property int cellH: 40
  readonly property int monthW: 7 * cellW + 6 * Theme.sp.xs
  readonly property int yearW: 3 * (7 * 22 + 2 * Theme.sp.sm) + 2 * Theme.sp.sm
  readonly property int inner: Cal.yearView ? yearW : monthW
  cardWidth: inner + 2 * Theme.sp.lg
  implicitWidth: yearW + 2 * Theme.sp.lg       // the widest: the window keeps one size
  cardHeight: col.implicitHeight + 2 * Theme.sp.lg
  animateHeight: true
  onDismissed: Cal.open = false

  property string hoverDay: ""

  // ── the field ─────────────────────────────────────────────────────────────
  property var editing: null             // the event being changed, or null: a new one
  property string repeat: "once"
  property string draft: ""
  readonly property bool composing: zone === "field" || draft !== ""

  // ── keyboard: "grid", "list" (its row `at`) or "field" ────────────────────
  property string zone: "grid"
  property int at: 0
  property bool ring: false              // the list's outline: only once the keyboard is used
  property var asking: null              // the event waiting for "delete?"
  property int choice: 1
  Timer { id: forget; interval: 5000; onTriggered: panel.asking = null }

  function toGrid() { zone = "grid"; asking = null; rest.forceActiveFocus() }
  signal typeHere()
  function toField() { zone = "field"; asking = null; typeHere() }   // (once it's there to take the keys)
  function toList(i) { zone = "list"; at = i; ring = true; asking = null; rest.forceActiveFocus() }
  function clear() { editing = null; repeat = "once"; draft = "" }
  function edit(e) {
    editing = e
    repeat = e.repeat
    draft = (e.time ? e.time + " " : "") + e.text
    toField()
  }
  function submit() {
    if (editing ? Cal.change(editing, draft, repeat) : Cal.add(Cal.day, draft, repeat)) { clear(); toGrid() }
  }
  function ask(e) { asking = e; choice = e.repeat === "once" ? 1 : 0; forget.restart() }
  function remove(e, onlyDay) {
    asking = null
    if (editing?.line === e.line) clear()
    Cal.remove(e, onlyDay ? Cal.day : "")
    if (zone === "list") {
      if (Cal.dayEvents.length === 0) toGrid()
      else at = Math.min(at, Cal.dayEvents.length - 1)
    }
  }
  function nextRepeat(d) {
    const n = C.REPEATS.length
    repeat = C.REPEATS[(C.REPEATS.indexOf(repeat) + d + n) % n]
  }
  // a click on a day; what's being typed for a new event goes along
  function choose(k) {
    Cal.pick(k)
    if (draft === "" || editing) { clear(); toGrid() }
  }
  Connections {
    target: Cal
    function onDayChanged() {
      panel.asking = null
      panel.hoverDay = ""
      if (panel.editing) panel.clear()
      if (panel.zone === "list") panel.zone = "grid"
    }
    function onYearViewChanged() { panel.hoverDay = ""; panel.clear(); panel.toGrid() }
    function onOpenChanged() { if (Cal.open) { panel.clear(); panel.ring = false; panel.toGrid() } }
  }

  FocusScope {
    id: keys
    anchors.fill: parent
    focus: true
    // has the focus whenever the field doesn't (the scope itself would only
    // hand it back to the field)
    Item { id: rest; focus: true }

    Keys.onPressed: e => {
      const k = e.key
      const n = Cal.dayEvents.length
      const left = k === Qt.Key_Left || k === Qt.Key_H, right = k === Qt.Key_Right || k === Qt.Key_L
      const up = k === Qt.Key_Up || k === Qt.Key_K, down = k === Qt.Key_Down || k === Qt.Key_J
      const enter = k === Qt.Key_Return || k === Qt.Key_Enter
      const tab = k === Qt.Key_Tab, back = k === Qt.Key_Backtab
      e.accepted = true

      if (k === Qt.Key_PageUp) { Cal.page(-1); return }
      if (k === Qt.Key_PageDown) { Cal.page(1); return }

      if (panel.zone === "field") {      // what the field itself didn't want
        if (up) n > 0 ? panel.toList(n - 1) : panel.toGrid()
        else if (!down) e.accepted = false
        return
      }
      if (k === Qt.Key_T || k === Qt.Key_Home) { Cal.goToday(); return }
      if (k === Qt.Key_Y) { Cal.yearView = !Cal.yearView; return }

      if (Cal.yearView) {
        if (left) Cal.moveMonths(-1)
        else if (right) Cal.moveMonths(1)
        else if (up) Cal.moveMonths(-3)
        else if (down) Cal.moveMonths(3)
        else if (enter) Cal.yearView = false
        else e.accepted = false
        return
      }
      if (panel.zone === "list") {
        const ev = Cal.dayEvents[panel.at]
        if (!ev) { panel.toGrid(); return }
        if (panel.asking) {
          if (left && ev.repeat !== "once") panel.choice = 0
          else if (right) panel.choice = 1
          else if (enter) panel.remove(ev, panel.choice === 0)
          else e.accepted = false
          return
        }
        if (down || tab) panel.at < n - 1 ? panel.toList(panel.at + 1) : panel.toField()
        else if (up || back) panel.at > 0 ? panel.toList(panel.at - 1) : panel.toGrid()
        else if (enter) panel.edit(ev)
        else if (k === Qt.Key_Delete || k === Qt.Key_Backspace) panel.ask(ev)
        else if (left || right) { panel.toGrid(); Cal.move(left ? -1 : 1) }
        else e.accepted = false
        return
      }
      if (left) Cal.move(-1)
      else if (right) Cal.move(1)
      else if (up) Cal.move(-7)
      else if (down) Cal.move(7)
      else if (enter) panel.toField()
      else if (tab) n > 0 ? panel.toList(0) : panel.toField()
      else e.accepted = false
    }
    Keys.onEscapePressed: {
      if (panel.asking) panel.asking = null
      else if (panel.composing) { panel.clear(); panel.toGrid() }
      else if (panel.zone === "list") panel.toGrid()
      else Cal.open = false
    }

    // under everything: the wheel, right- and middle-click
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.RightButton | Qt.MiddleButton
      onClicked: e => { if (e.button === Qt.RightButton) Cal.yearView = !Cal.yearView; else Cal.goToday() }
      property real acc: 0
      onWheel: w => {
        acc += w.angleDelta.y
        while (acc >= 120) { acc -= 120; Cal.page(-1) }
        while (acc <= -120) { acc += 120; Cal.page(1) }
      }
    }

    // taller than the screen (the year on a small one): it scrolls
    Flickable {
      anchors.fill: parent
      contentHeight: col.implicitHeight + 2 * Theme.sp.lg
      interactive: contentHeight > panel.room
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: col
        // it has its final width at once; only the card around it glides
        x: Math.round((parent.width - width) / 2)
        y: Theme.sp.lg
        width: panel.inner
        spacing: Theme.sp.md

        // ── the month's name · ‹ › today year ──────────────────────────────
        Section {
          host: panel
          order: 0
          count: 3
          width: parent.width
          Item {
            width: parent.width
            height: Theme.ctl.lg

            Row {
              anchors.verticalCenter: parent.verticalCenter
              spacing: Theme.sp.md
              Icon {
                anchors.verticalCenter: parent.verticalCenter
                glyph: "\u{f00ed}"
                size: Theme.display
                color: Theme.bright(Theme.hue.clock)
              }
              Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.sp.xxs
                Label {
                  text: (Cal.yearView ? "" : Qt.locale().standaloneMonthName(Cal.month) + " ") + Cal.year
                  color: Theme.textHi
                  font.pixelSize: Theme.textLg
                  font.bold: true
                }
                Label {
                  readonly property int count: {
                    if (Cal.yearView) return 0
                    let n = 0
                    for (let d = 1; d <= C.daysIn(Cal.year, Cal.month); d++)
                      n += Cal.on(C.key(new Date(Cal.year, Cal.month, d))).length
                    return n
                  }
                  text: panel.hoverDay !== "" ? Qt.formatDate(C.date(panel.hoverDay), "ddd d MMM") + " · " + Cal.away(panel.hoverDay)
                      : Cal.yearView ? (Cal.year === parseInt(Cal.today) ? "this year" : Math.abs(Cal.year - parseInt(Cal.today)) + (Math.abs(Cal.year - parseInt(Cal.today)) === 1 ? " year" : " years") + (Cal.year > parseInt(Cal.today) ? " ahead" : " ago"))
                      : count === 0 ? "no events" : count === 1 ? "1 event" : count + " events"
                  color: Theme.textLow
                  font.pixelSize: Theme.textSm
                }
              }
            }

            Row {
              anchors { right: parent.right; verticalCenter: parent.verticalCenter }
              spacing: Theme.sp.xs
              Button { icon: "\u{f0141}"; onClicked: Cal.page(-1) }
              Button { icon: "\u{f0142}"; onClicked: Cal.page(1) }
              Button { icon: "\u{f00f6}"; enabled: Cal.day !== Cal.today; onClicked: Cal.goToday() }
              Button { icon: "\u{f0570}"; on: Cal.yearView; hue: Theme.hue.clock; onClicked: Cal.yearView = !Cal.yearView }
            }
          }
        }

        Loader {
          id: body
          width: parent.width
          sourceComponent: Cal.yearView ? yearPart : monthPart
          onLoaded: if (panel.reveal.progress === 1) fresh.restart()
          Anim { id: fresh; target: body; property: "opacity"; from: 0; to: 1; kind: "enter" }
        }
      }
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  Component {
    id: monthPart
    Column {
      spacing: Theme.sp.md

      // ── the month ───────────────────────────────────────────────────────
      Section {
        host: panel
        order: 1
        count: 3
        width: parent.width
        spacing: Theme.sp.xs

        Row {
          spacing: Theme.sp.xs
          Repeater {
            model: 7                     // Monday first, whatever the locale says
            Label {
              required property int index
              width: panel.cellW
              height: Theme.iconLg
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
              text: Qt.locale().standaloneDayName((index + 1) % 7, Locale.ShortFormat).slice(0, 2)
              color: Theme.textLow
              font.pixelSize: Theme.textSm
            }
          }
        }

        Item {
          id: month
          width: parent.width
          height: 6 * panel.cellH + 5 * Theme.sp.xs     // always six weeks: nothing below jumps
          readonly property int lead: (new Date(Cal.year, Cal.month, 1).getDay() + 6) % 7

          // a new month comes in from the side it lies on
          readonly property int serial: Cal.year * 12 + Cal.month
          property int was: serial
          property bool still: false     // the outline jumps instead of gliding
          onSerialChanged: {
            slide.from = (serial > was ? 1 : -1) * Theme.sp.xl
            was = serial
            still = true
            come.restart()
            Qt.callLater(() => still = false)
          }
          transform: Translate { id: shift }
          ParallelAnimation {
            id: come
            Anim { id: slide; target: shift; property: "x"; to: 0; kind: "enter" }
            Anim { target: month; property: "opacity"; from: 0; to: 1; kind: "enter" }
          }

          Grid {
            columns: 7
            spacing: Theme.sp.xs
            Repeater {
              model: 42
              DayCell {
                id: cell
                required property int index
                readonly property date d: new Date(Cal.year, Cal.month, index - month.lead + 1)
                day: C.key(d)
                inMonth: d.getMonth() === Cal.month
                weekend: index % 7 > 4
                width: panel.cellW
                height: panel.cellH
                onClicked: panel.choose(day)
                onHoveredChanged: {
                  if (hovered) panel.hoverDay = day
                  else if (panel.hoverDay === day) panel.hoverDay = ""
                }
              }
            }
          }

          // the chosen day
          Rectangle {
            readonly property int slot: month.lead + parseInt(Cal.day.slice(8)) - 1
            x: slot % 7 * (panel.cellW + Theme.sp.xs)
            y: Math.floor(slot / 7) * (panel.cellH + Theme.sp.xs)
            width: panel.cellW
            height: panel.cellH
            radius: Theme.radius
            color: "transparent"
            border.width: Theme.line
            border.color: Cal.day === Cal.today ? Theme.textHi : Theme.accent
            Behavior on x { enabled: !month.still; Anim { kind: "hover" } }
            Behavior on y { enabled: !month.still; Anim { kind: "hover" } }
            Behavior on border.color { CAnim {} }
          }
        }
      }

      // ── the chosen day: its events, and the field ───────────────────────
      Section {
        host: panel
        order: 2
        count: 3
        width: parent.width

        Rectangle {
          width: parent.width
          height: dayCol.implicitHeight
          radius: Theme.radius
          color: Theme.well

          Column {
            id: dayCol
            width: parent.width

            Item {
              width: parent.width
              height: Theme.ctl.md + Theme.sp.xs
              Label {
                x: Theme.sp.md
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(C.date(Cal.day), "dddd d MMMM")
                color: Theme.textHi
                font.bold: true
              }
              Button {
                id: plus
                anchors { right: parent.right; rightMargin: Theme.sp.xs; verticalCenter: parent.verticalCenter }
                size: Theme.ctl.sm
                ghost: true
                icon: panel.composing ? "\u{f0156}" : "\u{f0415}"
                onClicked: if (panel.composing) { panel.clear(); panel.toGrid() } else panel.toField()
              }
              Label {
                anchors { right: plus.left; rightMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
                text: Cal.away(Cal.day)
                color: Cal.day === Cal.today ? Theme.accent : Theme.textLow
                font.pixelSize: Theme.textSm
              }
            }

            ListView {
              id: list
              readonly property int most: 6
              width: parent.width
              height: count > 0 ? Math.min(count, most) * (Theme.ctl.md + spacing) - spacing + Theme.sp.sm : 0
              visible: count > 0
              bottomMargin: Theme.sp.sm
              clip: true
              interactive: count > most
              boundsBehavior: Flickable.StopAtBounds
              spacing: Theme.sp.xxs
              model: Cal.dayEvents
              currentIndex: panel.zone === "list" ? panel.at : -1
              highlightFollowsCurrentItem: false
              onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
              delegate: EventRow {
                required property var modelData
                required property int index
                width: list.width
                event: Cal.dayEvents[index] ?? modelData
                focused: panel.ring && panel.zone === "list" && panel.at === index
                asking: panel.asking !== null && panel.asking.line === event.line
                choice: focused ? panel.choice : -1
                onEdit: panel.edit(event)
                onAsk: panel.ask(event)
                onRemoveDay: panel.remove(event, true)
                onRemoveAll: panel.remove(event, false)
              }
            }

            // ── the field: what it is · the time it understood ─────────────
            Rectangle {
              visible: panel.composing
              width: parent.width
              height: Theme.ctl.lg
              color: Theme.control

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                onClicked: panel.toField()
              }
              Icon {
                id: pencil
                visible: panel.editing !== null
                x: Theme.sp.md
                anchors.verticalCenter: parent.verticalCenter
                glyph: "\u{f03eb}"
                color: Theme.accent
              }
              TextInput {
                id: input
                anchors { left: parent.left; leftMargin: Theme.sp.md + (pencil.visible ? pencil.width + Theme.sp.md : 0); right: when.left; rightMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
                color: Theme.textBody
                selectionColor: Theme.controlPressed
                selectedTextColor: Theme.textHi
                font.family: Theme.font
                font.pixelSize: Theme.textMd
                clip: true
                maximumLength: 200
                renderType: Text.NativeRendering
                cursorDelegate: Rectangle {
                  width: Theme.line
                  color: Theme.accent
                  visible: input.activeFocus
                }
                onTextEdited: panel.draft = text
                onActiveFocusChanged: if (activeFocus) panel.zone = "field"
                function sync() { if (text !== panel.draft) { text = panel.draft; cursorPosition = text.length } }
                Connections {
                  target: panel
                  function onDraftChanged() { input.sync() }
                  function onTypeHere() { input.forceActiveFocus() }
                }
                Keys.onPressed: e => {
                  if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) panel.submit()
                  else if (e.key === Qt.Key_Tab) panel.nextRepeat(1)
                  else if (e.key === Qt.Key_Backtab) panel.nextRepeat(-1)
                  else return
                  e.accepted = true
                }
              }
              Chip {
                id: when
                readonly property string time: C.parseInput(panel.draft).time
                anchors { right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
                visible: panel.draft !== ""
                width: visible ? implicitWidth : 0
                text: time || "all day"
                textColor: time ? Theme.bright(Theme.hue.clock) : Theme.textMid
                color: Theme.controlPressed
              }
            }

            // ── how often ─────────────────────────────────────────────────
            Item {
              id: often
              visible: panel.composing
              width: parent.width
              height: Theme.ctl.md
              readonly property real cell: width / C.REPEATS.length
              Rectangle {
                x: C.REPEATS.indexOf(panel.repeat) * often.cell
                width: often.cell
                height: parent.height
                radius: Theme.radius
                color: Theme.onFill(Theme.hue.clock, false, false)
                Behavior on x { enabled: often.visible; Anim {} }
              }
              Repeater {
                model: C.REPEATS
                MouseArea {
                  id: seg
                  required property string modelData
                  required property int index
                  readonly property bool on: panel.repeat === modelData
                  x: index * often.cell
                  width: often.cell
                  height: often.height
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: panel.repeat = modelData
                  Label {
                    anchors.centerIn: parent
                    text: seg.modelData
                    color: seg.on ? Theme.textHi : seg.containsMouse ? Theme.textBody : Theme.textLow
                    font.pixelSize: Theme.textSm
                    font.bold: seg.on
                    Behavior on color { CAnim {} }
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  // ── the year ──────────────────────────────────────────────────────────────
  Component {
    id: yearPart
    Section {
      host: panel
      order: 1
      count: 3
      Grid {
        columns: 3
        spacing: Theme.sp.sm
        Repeater {
          model: 12
          Month {
            required property int index
            year: Cal.year
            month: index
            selected: index === Cal.month
            onClicked: Cal.openMonth(index)
          }
        }
      }
    }
  }
}
