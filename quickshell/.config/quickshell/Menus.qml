pragma Singleton
// Menus.qml — what the menus (Menu.qml) show, replacing the rofi ones:
//
//   apps       SUPER + D   app launcher; the apps you open most come first
//   clipboard  SUPER + V   cliphist history, with thumbnails for images
//   emoji      SUPER + .   a grid; copies the emoji, recent ones first
//   keybinds   SUPER + /   every bind with a description (from binds.lua)
//   toggles    SUPER + S   do not disturb, caffeine, night light, grayscale, layout
//   power      SUPER + M   lock, suspend, log out, reboot, shut down (all
//                          but lock ask for a second Enter)
//
// `qs ipc call menu toggle <mode>` (scripts/menu.sh) opens one, or closes it if
// it's the one already open. Each item: { icon, image, title, sub, right,
// keys, on, key, ask, act }; act() returns true to keep the menu open.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property string mode: ""            // "" = closed
  readonly property bool open: mode !== ""
  property string query: ""
  property string confirming: ""      // power: the item waiting for a second Enter

  function toggle(m) {
    if (mode === m) { close(); return }
    query = ""
    confirming = ""
    mode = m
    if (m === "clipboard") clip.reload()
    if (m === "keybinds") binds.reload()
    if (m === "toggles") Toggles.refresh()
  }
  function close() { mode = ""; query = ""; confirming = "" }

  readonly property string title: ({
    apps: "Apps", clipboard: "Clipboard", emoji: "Emoji",
    keybinds: "Keybinds", toggles: "Toggles", power: "Power",
  })[mode] ?? ""
  readonly property string modeIcon: ({
    apps: "\u{f003b}", clipboard: "\u{f0147}", emoji: "\u{f0785}",
    keybinds: "\u{f030c}", toggles: "\u{f0493}", power: "\u{f0425}",
  })[mode] ?? ""
  readonly property bool grid: mode === "emoji"
  readonly property int width: mode === "keybinds" ? 720 : 520
  readonly property int lines: mode === "keybinds" ? 14 : mode === "power" || mode === "toggles" ? 5 : 8

  readonly property string scripts: Toggles.scripts
  function run(cmd) { Quickshell.execDetached(["bash", "-c", cmd]) }

  // ── search ────────────────────────────────────────────────────────────────
  // Higher is better, -1 = no match: whole-title prefix > word prefix >
  // anywhere in the title > anywhere in the rest > letters in order.
  function score(item, q) {
    if (q === "") return 0
    const t = item.title.toLowerCase()
    const rest = (item.search ?? "").toLowerCase()
    if (t.startsWith(q)) return 100 - t.length / 100
    if (t.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 80
    if (t.includes(q)) return 60
    if (rest.includes(q)) return 40
    let i = 0
    for (const c of t) if (c === q[i]) i++
    return i === q.length ? 20 : -1
  }

  readonly property var items: {
    const all = mode === "apps" ? apps
              : mode === "clipboard" ? clip.items
              : mode === "emoji" ? emoji.items
              : mode === "keybinds" ? binds.items
              : mode === "toggles" ? toggleItems
              : mode === "power" ? powerItems : []
    const q = query.trim().toLowerCase()
    if (q === "") return all
    return all.map(it => ({ it, s: score(it, q) }))
              .filter(x => x.s >= 0)
              .sort((a, b) => b.s - a.s)
              .map(x => x.it)
  }

  // ── remembered between sessions: launch counts, recent emoji ──────────────
  FileView {
    id: stateFile
    path: Quickshell.statePath("menus.json")
    blockLoading: true
    onAdapterUpdated: writeAdapter()
    // First run: no file yet, write the empty one.
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
    JsonAdapter {
      id: saved
      property var launches: ({})
      property var recentEmoji: []
    }
  }

  // ── apps ──────────────────────────────────────────────────────────────────
  readonly property var apps: {
    const counts = saved.launches
    return DesktopEntries.applications.values
      .filter(e => !e.noDisplay)
      .map(e => ({
        icon: "", image: Quickshell.iconPath(e.icon, "application-x-executable"),
        title: e.name, sub: e.genericName || e.comment || "",
        search: [e.genericName, e.comment, (e.keywords ?? []).join(" "), e.id].join(" "),
        uses: counts[e.id] ?? 0,
        act: () => {
          const c = Object.assign({}, saved.launches)
          c[e.id] = (c[e.id] ?? 0) + 1
          saved.launches = c
          e.execute()
          return false
        },
      }))
      .sort((a, b) => b.uses - a.uses || a.title.localeCompare(b.title))
  }

  // ── clipboard (cliphist) ──────────────────────────────────────────────────
  QtObject {
    id: clip
    property var items: []
    property var decoding: []          // thumbnail files being written
    readonly property string thumbs: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-clip"

    function reload() { list.running = true }

    property Process list: Process {
      command: ["cliphist", "list"]
      stdout: StdioCollector {
        onStreamFinished: {
          const out = []
          const images = []
          for (const line of text.split("\n")) {
            const tab = line.indexOf("\t")
            if (tab < 0) continue
            const id = line.substr(0, tab)
            const preview = line.substr(tab + 1)
            const img = preview.match(/^\[\[ binary data (.+?) (png|jpe?g|webp|gif|bmp) (\d+)x(\d+) \]\]$/)
            if (img) images.push(id + "." + img[2])
            out.push({
              icon: img ? "\u{f02e9}" : "\u{f0147}",
              image: "",                  // set once the thumbnail is on disk
              thumb: img ? "file://" + clip.thumbs + "/" + id + "." + img[2] : "",
              title: img ? "Image " + img[3] + "×" + img[4] : preview.replace(/\s+/g, " ").trim(),
              sub: img ? img[2].toUpperCase() + " · " + img[1] : "",
              search: "",
              act: () => { root.run(`cliphist decode ${id} | wl-copy`); return false },
            })
          }
          clip.items = out
          // Thumbnails for the 40 newest images, decoded once into /run.
          clip.decoding = images.slice(0, 40)
          if (images.length > 0) {
            clip.decode.command = ["bash", "-c",
              'mkdir -p "$0"; for f in "$@"; do [ -s "$0/$f" ] || cliphist decode "${f%%.*}" > "$0/$f"; done',
              clip.thumbs].concat(images.slice(0, 40))
            clip.decode.running = true
          }
        }
      }
    }

    property Process decode: Process {
      // The thumbnails are written: show them.
      onExited: clip.items = clip.items.map(it =>
        it.thumb && clip.decoding.some(f => it.thumb.endsWith("/" + f))
          ? Object.assign({}, it, { image: it.thumb }) : it)
    }
  }

  // ── emoji (rofi-emoji's list) ─────────────────────────────────────────────
  QtObject {
    id: emoji
    property var all: []
    readonly property var items: {
      const recent = saved.recentEmoji
      if (recent.length === 0 || root.query.trim() !== "") return all
      const byChar = {}
      for (const e of all) byChar[e.icon] = e
      const first = recent.map(c => byChar[c]).filter(e => e)
      return first.concat(all.filter(e => !recent.includes(e.icon)))
    }

    property FileView file: FileView {
      path: "/usr/share/rofi-emoji/all_emojis.txt"
      onLoaded: {
        const out = []
        for (const line of text().split("\n")) {
          const f = line.split("\t")
          if (f.length < 4) continue
          const char = f[0]
          out.push({
            icon: char, image: "", title: f[3], sub: f[1], search: (f[4] ?? "") + " " + f[2],
            act: () => {
              Quickshell.execDetached(["wl-copy", char])
              const r = [char].concat(saved.recentEmoji.filter(c => c !== char)).slice(0, 27)
              saved.recentEmoji = r
              Osd.show(char + "  copied", -1)
              return false
            },
          })
        }
        emoji.all = out
      }
    }
  }

  // ── keybinds (hyprctl binds) ──────────────────────────────────────────────
  QtObject {
    id: binds
    property var items: []
    function reload() { proc.running = true }

    property Process proc: Process {
      command: ["hyprctl", "binds", "-j"]
      stdout: StdioCollector {
        onStreamFinished: {
          let list = []
          try { list = JSON.parse(text) } catch (e) { return }
          const nice = { mouse_down: "wheel ↓", mouse_up: "wheel ↑", mouse: "mouse",
                         PERIOD: ".", SLASH: "/", grave: "`", ESCAPE: "Esc", RETURN: "Enter",
                         SPACE: "Space", minus: "-", equal: "=" }
          binds.items = list.filter(b => b.has_description).map(b => {
            const m = b.modmask
            const keys = []
            if (m & 64) keys.push("SUPER")
            if (m & 4) keys.push("CTRL")
            if (m & 8) keys.push("ALT")
            if (m & 1) keys.push("SHIFT")
            let k = b.key.startsWith("mouse:") ? "mouse " + b.key.substr(6) : (nice[b.key] ?? b.key)
            if (k.startsWith("XF86")) k = k.substr(4)
            keys.push(k)
            return { icon: "", image: "", title: b.description, sub: "", keys: keys,
                     search: keys.join(" "), act: () => false }
          })
        }
      }
    }
  }

  // ── toggles (stay open: Enter flips, the state updates in place) ──────────
  readonly property var toggleItems: [
    { icon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}", title: "Do not disturb", on: Notifs.dnd,
      sub: Notifs.dnd ? "notifications are kept quiet" : "notifications pop up",
      act: () => { Notifs.toggleDnd(); return true } },
    { icon: "\u{f0f4}", title: "Caffeine", on: Toggles.caffeine,
      sub: Toggles.caffeine ? "no dimming, lock or sleep" : "dims at 2 min, locks at 3",
      act: () => { root.run(root.scripts + "caffeine.sh --toggle"); return true } },
    { icon: "\u{f0594}", title: "Night light", on: Toggles.night,
      sub: Toggles.night ? "warm screen, 3500K" : "normal colours",
      act: () => { root.run(root.scripts + "sunset.sh"); return true } },
    { icon: "\u{f0301}", title: "Grayscale", on: Toggles.grayscale,
      sub: Toggles.grayscale ? "the whole screen in gray" : "normal colours",
      act: () => { root.run(root.scripts + "grayscale.sh"); return true } },
    { icon: Toggles.layout === "scrolling" ? "\u{f056c}" : "\u{f0574}", title: "Layout",
      right: Toggles.layout, sub: "scrolling ↔ dwindle",
      act: () => {
        Quickshell.execDetached(["hyprctl", "eval", "toggle_layout()"])
        layoutRefresh.restart()
        return true
      } },
  ]
  Timer { id: layoutRefresh; interval: 150; onTriggered: Toggles.refresh() }

  // ── power: everything but Lock asks for a second Enter ───────────────────
  // The list never changes (MenuRow shows the asking state itself), so the
  // rows aren't rebuilt under the mouse while you confirm.
  function powerItem(key, icon, title, cmd, confirm) {
    return {
      key: key, icon: icon, title: title,
      ask: confirm ? "Enter again to " + title.toLowerCase() + ", Esc to go back" : "",
      act: () => {
        if (confirm && root.confirming !== key) { root.confirming = key; return true }
        root.run(cmd)
        return false
      },
    }
  }
  readonly property var powerItems: [
    powerItem("lock", "\u{f033e}", "Lock", "pidof hyprlock || hyprlock", false),
    powerItem("suspend", "\u{f04b2}", "Suspend", "systemctl suspend", true),
    powerItem("logout", "\u{f0343}", "Log out", 'loginctl terminate-user "$USER"', true),
    powerItem("reboot", "\u{f0709}", "Reboot", "systemctl reboot", true),
    powerItem("shutdown", "\u{f0425}", "Shut down", "systemctl poweroff", true),
  ]
}
