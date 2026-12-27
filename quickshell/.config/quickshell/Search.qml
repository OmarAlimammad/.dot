// Search.qml — the menu, just under the bar (what's in it: Menus.qml). A
// few rows, each opens a list; or type, that searches everything in them.
//
//   ↑ ↓             move (also Ctrl + J / K, Ctrl + P / N, PgUp / PgDn)
//   → / Enter       open the list; Enter / click: do it
//   ← / Backspace   on an empty line: back (also Shift + Tab)
//   type            search; the rest of the best match shows in gray, → takes it
//   Ctrl + Enter    an app: a new window; a file: its folder
//   Ctrl + 1 … 9    that row
//   ← →             along a line of emoji, and in their grid
//   Tab             only this kind of thing, for what's typed
//   Esc             clears the line, then closes; a click outside closes
//   Ctrl + T        clipboard: move the text to the templates
//   Del             templates, timers: delete the selected one
//   +               timers: a minute more (five, once the time is up)
//
// It slides in from behind the bar like the panels (DropPanel.qml), and can be
// typed into from the first moment: the window is always loaded, only hidden
// (shell.qml). Inside, nothing glides. The rows are a fixed set, filled with
// the results from `first` on, so typing never builds anything.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: win

  required property Reveal reveal

  readonly property string shape: Menus.shape
  readonly property bool texts: shape === "texts"      // the clipboard, the templates
  readonly property bool grid: shape === "grid"
  readonly property var items: Menus.items
  readonly property var on: items[current] ?? null
  property int current: 0
  property int first: 0                 // the row at the top (in the grid: a row of cells)
  property int pick: 0                  // which of a line of emoji
  property bool numbers: false          // Ctrl is held

  // ── sizes ──
  readonly property int cardW: 440       // everywhere: going in and out must not make it jump
  readonly property int head: 56
  readonly property int pad: Theme.sp.sm
  readonly property int rowH: 42
  readonly property int most: 11         // the menu itself has that many
  readonly property int listW: cardW - 2 * pad
  readonly property int cols: 9
  readonly property int cell: 47
  readonly property int gridRows: 7
  readonly property int lines: grid ? Math.ceil(items.length / cols) : items.length
  readonly property int fits: grid ? gridRows : most         // … of those at once
  readonly property int bodyH: grid ? gridRows * cell + pad
                             : items.length > 0 ? Math.min(items.length, most) * rowH + pad
                             : Menus.scope !== "" ? rowH + pad : 0      // "Nothing found"

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
  anchors.top: true
  readonly property bool fullscreen: Fullscreen.on(screen?.name ?? "")
  readonly property int top_: (Toggles.bar && !fullscreen ? Theme.barHeight : 0) + Theme.gap
  implicitWidth: cardW
  implicitHeight: Theme.barHeight + Theme.gap + head + Math.max(most * rowH, gridRows * cell) + pad      // one size: only the card grows
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: fullscreen ? WlrLayer.Overlay : WlrLayer.Top      // behind the bar, but over a fullscreen window
  WlrLayershell.namespace: "quickshell-search"
  WlrLayershell.keyboardFocus: reveal.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  color: "transparent"
  visible: reveal.alive
  mask: reveal.open ? onCard : nothing
  Region { id: nothing }
  Region { id: onCard; item: card }

  // a click anywhere else closes it (once its window is really there)
  HyprlandFocusGrab {
    active: win.reveal.open && win.backingWindowVisible
    windows: [win]
    onCleared: if (win.reveal.open) Menus.close()
  }

  // ── moving ──
  function top() { current = 0; first = 0; pick = 0 }
  Connections {
    target: Menus
    function onOpened() { input.text = Menus.query; win.numbers = false; win.lastMouse = Qt.point(-1, -1); win.top(); win.go(Menus.start); input.forceActiveFocus() }
    function onQueryChanged() { if (input.text !== Menus.query) input.text = Menus.query; win.top() }
  }
  onItemsChanged: {
    if (current >= items.length) current = Math.max(0, items.length - 1)
    first = Math.max(0, Math.min(first, lines - fits))
  }
  onCurrentChanged: { pick = 0; Menus.confirming = "" }

  function go(to) {
    if (items.length === 0) return
    current = Math.max(0, Math.min(items.length - 1, to))
    const line = grid ? Math.floor(current / cols) : current
    if (line < first) first = line
    else if (line >= first + fits) first = line - fits + 1
  }
  function down(n) {
    if (!grid) { go(current + n); return }
    const row = Math.max(0, Math.min(lines - 1, Math.floor(current / cols) + n))
    go(row * cols + current % cols)
  }
  function scroll(n) { first = Math.max(0, Math.min(lines - fits, first + n)) }

  // Hover selects only when the mouse really moved: rows filled anew under a
  // resting pointer mustn't steal the selection.
  property point lastMouse: Qt.point(-1, -1)
  function hoverAt(i, p) {
    const known = lastMouse.x >= 0
    if (known && Math.abs(p.x - lastMouse.x) < 1 && Math.abs(p.y - lastMouse.y) < 1) return
    lastMouse = p
    if (known && i < items.length) current = i      // the first one only says where it rests
  }

  function choose(i, fresh) {
    const it = items[i]
    if (it) Menus.choose(it.emojis ? it.emojis[i === current ? pick : 0] : it, fresh)
  }

  // 0 … 1: what's under the line follows the card in a moment later
  readonly property real follow: Math.max(0, (reveal.progress - Theme.stagger / 2) / (1 - Theme.stagger / 2))

  FirstFrame { reveal: win.reveal }

  Rectangle {
    id: card
    width: win.cardW
    height: win.head + win.bodyH
    y: Math.round(win.top_ - (win.top_ + height) * (1 - win.reveal.progress))
    color: Theme.alpha(Theme.bg0, 0.97)
    border.width: 1
    border.color: Theme.bg2
    clip: true

    // under everything: the wheel, and clicks that hit nothing
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      property real acc: 0
      onWheel: w => {
        acc += w.angleDelta.y
        const n = Math.trunc(acc / 120)
        acc -= n * 120
        if (n !== 0) win.scroll(-n * (win.grid ? 1 : 2))
      }
    }

    // ── the line ──
    Icon {
      id: glass
      x: 20
      y: Math.round((win.head - height) / 2)
      glyph: Menus.glyph
      size: 18
      color: Menus.scope === "" ? Theme.textMid : Menus.hue
      animateColor: false
    }
    TextInput {
      id: input
      anchors { left: glass.right; leftMargin: 20; right: parent.right; rightMargin: 20 }
      y: Math.round((win.head - height) / 2)
      color: Theme.textHi
      selectionColor: Theme.controlPressed
      selectedTextColor: Theme.textHi
      font.family: Theme.font
      font.pixelSize: 17
      clip: true
      focus: true
      cursorDelegate: Rectangle { width: Theme.line; color: Menus.scope === "clipboard" ? Menus.hue : Theme.accent }
      renderType: Text.NativeRendering
      onTextEdited: Menus.type(text)

      // empty: where you are; else the rest of the selected one's name
      readonly property string rest: {
        const t = win.texts || win.on?.emojis ? "" : win.on?.title ?? ""
        return text !== "" && t.toLowerCase().startsWith(text.toLowerCase()) ? t.slice(text.length) : ""
      }
      Label {
        x: input.text === "" ? Theme.sp.sm : input.contentWidth + Theme.line
        text: input.text === "" ? Menus.placeholder : input.rest
        visible: x + 20 < input.width
        width: input.width - x
        color: Theme.textOff
        font.pixelSize: 17
      }

      Timer { id: held; interval: 250; onTriggered: win.numbers = true }
      Keys.onReleased: e => { if (e.key === Qt.Key_Control) { held.stop(); win.numbers = false } }
      Keys.onPressed: e => {
        const k = e.key
        const ctrl = (e.modifiers & Qt.ControlModifier) !== 0
        const again = e.isAutoRepeat
        const atEnd = cursorPosition === text.length && selectedText === ""
        const line = win.grid || !!win.on?.emojis
        e.accepted = true
        if (k === Qt.Key_Control) { if (!again) held.restart(); e.accepted = false }
        else if (k === Qt.Key_Escape) { if (again) return; if (Menus.query !== "") Menus.query = ""; else Menus.close() }
        // (held down it does nothing more: it could say yes to a shutdown)
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) { if (!again) win.choose(win.current, ctrl) }
        else if (ctrl && k >= Qt.Key_1 && k <= Qt.Key_9) { if (!again && !win.grid && k - Qt.Key_1 < win.most) { const i = win.first + k - Qt.Key_1; if (win.items[i]) { win.current = i; win.choose(i, false) } } }
        else if (k === Qt.Key_Down || (ctrl && (k === Qt.Key_J || k === Qt.Key_N))) win.down(1)
        else if (k === Qt.Key_Up || (ctrl && (k === Qt.Key_K || k === Qt.Key_P))) win.down(-1)
        else if (k === Qt.Key_PageDown) win.down(win.fits - 1)
        else if (k === Qt.Key_PageUp) win.down(1 - win.fits)
        else if (k === Qt.Key_Tab) { if (!again) Menus.narrow(win.on) }
        else if (k === Qt.Key_Backtab) { if (!again) Menus.back() }
        // holding it down empties the line, but doesn't leave the scope
        else if (k === Qt.Key_Backspace && text === "" && Menus.scope !== "") { if (!again) Menus.back() }
        else if (line && k === Qt.Key_Right) { if (win.grid) win.go(win.current + 1); else win.pick = Math.min(win.on.emojis.length - 1, win.pick + 1) }
        else if (line && k === Qt.Key_Left && !(win.grid && win.current === 0 && text === "")) { if (win.grid) win.go(win.current - 1); else win.pick = Math.max(0, win.pick - 1) }
        else if (k === Qt.Key_Left && text === "" && Menus.scope !== "") { if (!again) Menus.back() }
        else if (k === Qt.Key_Right && atEnd && text !== "" && rest !== "") Menus.query = win.on.title
        else if (k === Qt.Key_Right && atEnd && win.on?.door) { if (!again) win.choose(win.current, false) }
        else if (ctrl && k === Qt.Key_T && Menus.scope === "clipboard") { if (!again && win.on?.keep) win.on.keep() }
        // inside the text it still deletes letters
        else if (k === Qt.Key_Delete && atEnd && (Menus.scope === "templates" || Menus.scope === "timer")) { if (!again && win.on?.remove) win.on.remove() }
        else if ((k === Qt.Key_Plus || k === Qt.Key_Equal) && text === "" && Menus.scope === "timer" && win.on?.more) win.on.more()
        else e.accepted = false
      }
    }

    // ── the results ──
    Item {
      visible: !win.grid
      x: win.pad
      y: win.head
      width: win.listW
      height: win.bodyH
      opacity: win.follow
      transform: Translate { y: -Theme.rise * (1 - win.follow) }
      Repeater {
        model: win.most
        SearchRow {
          required property int index
          readonly property int at: win.first + index
          y: index * win.rowH
          width: win.listW
          height: win.rowH
          small: win.texts
          item: win.grid || index >= win.most ? null : win.items[at] ?? null
          selected: at === win.current
          pick: win.pick
          number: win.numbers && index < 9 ? index + 1 : 0
          onHovered: p => win.hoverAt(at, p)
          onPicked: i => { if (selected) win.pick = i }
          onChosen: fresh => { win.current = at; win.choose(at, fresh) }
        }
      }
      Label {
        visible: win.items.length === 0 && Menus.scope !== ""
        x: Theme.sp.md
        height: win.rowH
        verticalAlignment: Text.AlignVCenter
        text: Menus.scope === "files" && Menus.query.trim().length < 4 ? "No file of yours so far: keep typing"
            : Menus.scope === "timer" ? "A time first: 10, 1:30, 20 pasta"
            : Menus.query !== "" ? "Nothing found"
            : Menus.scope === "templates" ? "None yet: Ctrl + T on a text in the clipboard" : "Nothing here"
        width: win.listW - 2 * Theme.sp.md
        color: Theme.textLow
      }
    }

    // emoji
    Grid {
      visible: win.grid
      x: win.pad
      y: win.head
      columns: win.cols
      opacity: win.follow
      transform: Translate { y: -Theme.rise * (1 - win.follow) }
      Repeater {
        model: win.grid ? win.cols * win.gridRows : 0
        EmojiCell {
          required property int index
          readonly property int at: win.first * win.cols + index
          width: win.cell
          height: win.cell
          glyph: win.items[at]?.icon ?? ""
          selected: at === win.current && glyph !== ""
          onHovered: p => win.hoverAt(at, p)
          onChosen: { win.current = at; win.choose(at, false) }
        }
      }
    }
  }
}
