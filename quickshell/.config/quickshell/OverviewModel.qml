// OverviewModel.qml — what the overview shows (OverviewSurface.qml draws it):
//
//   rows     the workspaces from top to bottom: the scratchpad, 1, 2 … Only those
//            with windows, the one you look at, and the first empty one
//   at, ws   the selected window ("" on an empty workspace) and its workspace
//   query    what's typed: then only the windows that fit are left, the best first
//   places   where every window goes, by address: { x, y, s, on }, the middle of
//            its left and top edge, how much smaller than it is, and if it shows
//
// The windows, their columns and names come from Cols.qml.

import QtQuick
import Quickshell.Hyprland
import "near.js" as Near

QtObject {
  id: root

  required property real width
  required property real height
  required property real top             // the bar is above this

  property string query: ""
  property string at: ""
  property string ws: ""
  property var was: ({})                 // workspace → the window selected there last

  readonly property string home: Hyprland.focusedWorkspace?.name ?? "1"      // where you came from
  readonly property int numbered: 5      // MAX_WS in helpers.lua

  // ── the workspaces ────────────────────────────────────────────────────────
  readonly property var windows: Cols.windows.filter(w => !w.workspace.name.startsWith("special"))
  readonly property var byAddress: { const m = {}; for (const w of windows) m[w.address] = w; return m }
  readonly property var addresses: windows.map(w => w.address)
  readonly property var rows: {
    const on = {}
    for (const w of windows) { const n = w.workspace.name; if (on[n]) on[n].push(w); else on[n] = [w] }
    const names = new Set(Object.keys(on)).add(ws || home)
    for (let i = 1; i <= numbered; i++) if (!on[i]) { names.add(String(i)); break }
    const place = n => n === "scratch" ? 0 : Number(n) || 99
    return [...names].sort((a, b) => place(a) - place(b)).map(n => ({ name: n, columns: Cols.arrange(on[n] ?? [], true) }))
  }
  readonly property int row: Math.max(0, rows.findIndex(r => r.name === ws))
  function spot(address) {               // its column in the row it's in, and where in the stack
    const r = rows.find(r => r.name === byAddress[address]?.workspace.name)
    for (let c = 0; r && c < r.columns.length; c++) {
      const i = r.columns[c].wins.findIndex(w => w.address === address)
      if (i >= 0) return { col: c, i: i }
    }
    return { col: 0, i: 0 }
  }
  // the last one used first
  readonly property var recent: windows.slice().sort((a, b) => Cols.when(b) - Cols.when(a)).map(w => w.address)

  // ── moving the selection ──────────────────────────────────────────────────
  function select(address) {
    const w = byAddress[address]
    if (!w) return
    was[w.workspace.name] = address
    ws = w.workspace.name
    at = address
  }
  function look(name) {
    const known = byAddress[was[name]]?.workspace.name === name ? was[name] : ""
    const to = known || recent.find(a => byAddress[a].workspace.name === name)
    if (to) select(to); else { ws = name; at = "" }
  }
  function lookBy(d) { const r = rows[row + d]; if (r) look(r.name) }
  function step(dx, dy) {
    if (query !== "") {
      const i = found.indexOf(at) + dx + dy * grid.cols
      if (i >= 0 && i < found.length) at = found[i]
      return
    }
    const columns = rows[row]?.columns ?? [], s = spot(at)
    if (dx !== 0) { const c = columns[s.col + dx]; if (c) select(c.wins[c.at].address); return }
    const mate = columns[s.col]?.wins[s.i + dy]
    if (mate) select(mate.address); else lookBy(dy)
  }
  function cycle(d) {                    // Tab: by when you used them
    const l = query !== "" ? found : recent
    if (l.length === 0) return
    const to = l[(l.indexOf(at) + d + l.length) % l.length]
    if (query !== "") at = to; else select(to)
  }

  function start() { query = ""; was = {}; look(home) }

  // A window that's gone, or went to another workspace
  onWindowsChanged: {
    if (ws === "") return                // not started yet
    const w = byAddress[at]
    if (w) { if (query === "" && w.workspace.name !== ws) select(at) }
    else if (query.trim() === "") look(ws || home)
  }

  // ── typing ────────────────────────────────────────────────────────────────
  // Every word has to be in the app's name or the title. If nothing fits:
  // letters left out, then typos, as in the menu.
  function label(address) {
    const w = byAddress[address]
    if (!w) return { name: "", title: "" }
    const title = (Cols.titles[address] ?? w.title).replace(/^[✳✻✽⠀-⣿·✢✶\s]+/, "").trim()
    const name = Cols.name(w.class, title)
    const app = Sys.entry(w.class)?.name ?? w.class
    let rest = title.endsWith(" - " + app) ? title.slice(0, -3 - app.length) : title
    if (rest.toLowerCase().startsWith(name + " ")) rest = rest.slice(name.length + 1)
    return { name: name, title: rest.toLowerCase() === name ? "" : rest }
  }
  readonly property var found: {
    const q = query.trim().toLowerCase()
    if (q === "") return []
    const all = recent.map((a, i) => {
      const l = label(a), name = l.name + " " + (Sys.entry(byAddress[a]?.class ?? "")?.name ?? "").toLowerCase()
      return { a: a, i: i, name: name, text: name + " " + l.title.toLowerCase() }
    })
    const starts = (text, word) => text.startsWith(word) || new RegExp("[^a-z0-9]" + word.replace(/[^a-z0-9]/g, "\\$&")).test(text)
    let l = all.map(x => Object.assign(x, { s: q.split(/\s+/).reduce((s, p) =>
      s < 0 || !x.text.includes(p) ? -1 : s + (starts(x.name, p) ? 3 : starts(x.text, p) ? 2 : 1), 0) })).filter(x => x.s >= 0)
    const words = x => [...x.text].map(c => Near.letter(c) ? c : " ").join("").split(/\s+/).filter(w => w !== "")
    if (l.length === 0) l = all.map(x => Object.assign(x, { s: Near.letters(x.name, words(x), q) })).filter(x => x.s > 0)
    if (l.length === 0) l = all.map(x => Object.assign(x, { s: -Near.typos(words(x), q, 4) })).filter(x => x.s <= 0)
    return l.sort((a, b) => b.s - a.s || a.i - b.i).map(x => x.a)
  }
  // something else typed: the best one. (`found` changes after `query`.)
  property bool retyped: false
  onQueryChanged: {
    if (query.trim() !== "") retyped = true
    else if (byAddress[at]) select(at)
    else look(ws || home)
  }
  onFoundChanged: {
    if (query.trim() === "") return
    if (retyped || !found.includes(at)) at = found[0] ?? ""
    retyped = false
  }

  // ── where everything goes ─────────────────────────────────────────────────
  readonly property real big: 0.52       // the workspace you look at
  readonly property real small: 0.155    // the others
  readonly property real gapBig: 28
  readonly property real gapSmall: 12
  readonly property real side: 120       // free on the left and right of a small row, for its number
  readonly property real rowBig: big * (height - top)
  readonly property real rowSmall: small * (height - top)
  readonly property real between: Math.round((height - top - rowBig - 2 * rowSmall) / 4.2)
  readonly property real middle: Math.round(top + (height - top) / 2 - between * 0.12)

  function rowMiddle(i) {                // how far down row i is
    const d = i - row
    return d === 0 ? middle
      : middle + Math.sign(d) * (rowBig / 2 + between + rowSmall / 2 + (Math.abs(d) - 1) * (rowSmall + between / 2))
  }
  // the row a point is in
  function rowAt(y) {
    let best = row, far = Infinity
    rows.forEach((r, i) => {
      const d = Math.max(0, Math.abs(y - rowMiddle(i)) - (i === row ? rowBig : rowSmall) / 2)
      if (d < far) { far = d; best = i }
    })
    return best
  }

  // the windows that fit, as large as they can be
  readonly property var area: Qt.rect(side, top + (height - top) * 0.25, width - 2 * side, (height - top) * 0.62)
  readonly property int caption: 44
  readonly property int gapGrid: 40
  readonly property var grid: {
    const n = Math.max(1, found.length), ratio = width / (height - top)
    let best = { cols: 1, w: 0, h: 0 }
    for (let c = 1; c <= n; c++) {
      const r = Math.ceil(n / c)
      const w = Math.min((area.width - (c - 1) * gapGrid) / c, ((area.height - (r - 1) * gapGrid / 2) / r - caption) * ratio, width * 0.5)
      if (w > best.w) best = { cols: c, w: w, h: w / ratio }
    }
    return best
  }

  readonly property var places: {
    const out = {}
    const searching = query.trim() !== ""
    rows.forEach((r, i) => {
      const here = i === row
      const size = c => c.wins.map(w => byAddress[w.address]?.size ?? [1, 1])
      const wide = c => Math.max(...size(c).map(s => s[0])), high = c => size(c).reduce((s, v) => s + v[1], 0)
      const gap = here ? gapBig : gapSmall
      const gaps = gap * (r.columns.length - 1), all = r.columns.reduce((s, c) => s + wide(c), 0)
      const s = here ? big : Math.min(small, (width - 2 * side - gaps) / Math.max(1, all))
      let x = (width - all * s - gaps) / 2
      if (here && byAddress[at]?.workspace.name === r.name) {      // the selected column in the middle
        const col = spot(at).col
        x = width / 2
        for (let c = 0; c < col; c++) x -= wide(r.columns[c]) * s + gap
        if (r.columns[col]) x -= wide(r.columns[col]) * s / 2
      }
      for (const c of r.columns) {
        const mates = 6 * (c.wins.length - 1)
        let y = rowMiddle(i) - (high(c) * s + mates) / 2
        for (const w of c.wins) {
          const z = byAddress[w.address]?.size ?? [1, 1]
          out[w.address] = { x: x + (wide(c) - z[0]) * s / 2, y: y, s: s, on: !searching, here: here }
          y += z[1] * s + 6
        }
        x += wide(c) * s + gap
      }
    })
    if (searching) {
      const g = grid, lines = Math.ceil(found.length / g.cols), each = g.h + caption + gapGrid / 2
      const y0 = area.y + Math.max(0, (area.height - lines * each + gapGrid / 2) / 2)
      found.forEach((a, i) => {
        const line = Math.floor(i / g.cols), n = Math.min(g.cols, found.length - line * g.cols)
        const z = byAddress[a]?.size ?? [1, 1], s = Math.min(g.w / z[0], g.h / z[1])
        const x = (width - n * g.w - (n - 1) * gapGrid) / 2 + (i % g.cols) * (g.w + gapGrid)
        out[a] = { x: x + (g.w - z[0] * s) / 2, y: y0 + line * each + (g.h - z[1] * s) / 2, s: s, on: true, here: true }
      })
    }
    return out
  }
}
