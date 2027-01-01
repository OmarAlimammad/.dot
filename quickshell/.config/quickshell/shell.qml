//@ pragma IconTheme Gruvbox-Plus-Dark
// shell.qml — quickshell's entry point: the bar (one per screen), the OSD,
// notification popups and panel, the menus and the settings panel.
//
// Started by Hyprland (autostart.lua); restart: ~/.config/hypr/scripts/bar.sh
//
// IPC (qs ipc call …):
//   osd popup <text> <n>            show the OSD (n = 0-100, of what the text says; -1 = just the text)
//   notifs dnd / toggleDnd / setDnd <true|false> / panel / clear / dismiss / restore
//   menu toggle <all|apps|clipboard|templates|emoji|keybinds> / close
//   bar refresh / toggle / background   recheck the toggles; show / hide the bar; its background on / off
//   caffeine state / toggle / set <true|false>
//   settings toggle / unfold <wifi|bluetooth|output|input>
//   calendar toggle                 (CalendarPanel.qml)
//   system toggle                   (SystemPanel.qml)
//   timer toggle / start "<10 tea>" / stop / busy   (Chrono.qml; the menu shows them)
//   overview toggle                 every window of every workspace (Overview.qml)
//   motion state / toggle / reduce <true|false>   reduced motion (Theme.qml)
//   lock lock / preview             the lock screen (Lock.qml)
//   shot take                       a screenshot (Shot.qml)
//   record toggle / stop / pause / state   the screen recorder (Record.qml)
//   share ask / asking / drop       screen sharing: scripts/share.sh only (Share.qml)

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

ShellRoot {
  // ── the lock: these two stay FIRST, in this order ─────────────────────────
  // When quickshell reloads, it hands the running lock over to the new config.
  // It finds it by its place in this list and nothing else (a reloadableId
  // doesn't count up here): put something above them, save while the screen is
  // locked, and the lock screen is gone with the session still locked.
  //
  // The Wayland session lock (state and UI: Lock.qml, LockSurface.qml) has to
  // live here in the shell's tree: inside a singleton quickshell never sets it
  // up, and locking silently does nothing.
  // `held` survives quickshell reloading itself, so a reload while locked
  // stays locked: the new lock takes over the old one.
  PersistentProperties {
    id: held
    reloadableId: "session-lock"
    property bool locked: false
    onLoaded: Lock.wanted = locked
  }
  WlSessionLock {
    id: sessionLock
    locked: held.locked
    // Whatever ended it (unlocking, or the compositor refusing the lock),
    // stop wanting it too, so the next lock always gets through.
    onLockStateChanged: if (!locked) Lock.wanted = false

    WlSessionLockSurface {
      color: Theme.bg0h
      LockSurface {
        anchors.fill: parent
      }
    }
  }
  Connections {
    target: Lock
    function onWantedChanged() { held.locked = Lock.wanted }
  }
  // Locked, but by nobody any more (that hand-over failed, or quickshell died
  // and is back)? Then this puts hyprlock up, to have somewhere to type.
  Component.onCompleted: Quickshell.execDetached([Toggles.scripts + "lock.sh", "rescue"])

  // ── everything else ───────────────────────────────────────────────────────
  Variants {
    model: Quickshell.screens
    Bar {}
  }

  // clicks at the screen's edges, around the panels
  EdgeGuard {
    panel: notifsReveal.alive || menuReveal.alive || settingsReveal.alive
           || calendarReveal.alive || systemReveal.alive || shareReveal.alive
  }

  Popups {}

  BatteryWatch {}

  LayoutWatch {}                    // the OSD shows the keyboard layout on a switch

  // the panels: loaded when they open, unloaded once they're off the screen
  // (DropPanel.qml, Reveal.qml)
  Reveal {
    id: notifsReveal
    open: Notifs.panelOpen
    waits: true
    enterDuration: Theme.dur.panel
    exitDuration: Theme.dur.panelExit
  }
  LazyLoader {
    active: notifsReveal.alive
    Panel { reveal: notifsReveal }
  }

  Reveal {
    id: menuReveal
    open: Menus.open
    waits: true
    onAliveChanged: if (!alive) Menus.gone()
  }
  // always loaded, only hidden: it has to be there the moment the key is pressed
  Search { reveal: menuReveal }
  // straight from Hyprland, without starting a `qs ipc` first (0.05 s)
  GlobalShortcut { name: "search"; description: "The menu"; onPressed: Menus.toggle("all") }

  // the overview: loaded when it opens (OverviewSurface.qml)
  Reveal {
    id: overviewReveal
    open: Overview.open
    waits: true
    enterDuration: Theme.dur.panel
    exitDuration: Theme.dur.enter
  }
  LazyLoader {
    active: overviewReveal.alive
    OverviewSurface { reveal: overviewReveal }
  }
  GlobalShortcut { name: "overview"; description: "The overview"; onPressed: Overview.toggle() }
  IpcHandler {
    target: "overview"
    function toggle(): void { Overview.toggle() }
  }

  Reveal {
    id: settingsReveal
    open: Settings.open
    waits: true
    enterDuration: Theme.dur.panel
    exitDuration: Theme.dur.panelExit
  }
  LazyLoader {
    active: settingsReveal.alive
    SettingsPanel { reveal: settingsReveal }
  }

  Reveal {
    id: calendarReveal
    open: Cal.open
    waits: true
    enterDuration: Theme.dur.panel
    exitDuration: Theme.dur.panelExit
  }
  LazyLoader {
    active: calendarReveal.alive
    CalendarPanel { reveal: calendarReveal }
  }
  IpcHandler {
    target: "calendar"
    function toggle(): void { Cal.toggle(false) }
  }

  Reveal {
    id: systemReveal
    open: Sys.open
    waits: true
    enterDuration: Theme.dur.panel
    exitDuration: Theme.dur.panelExit
  }
  LazyLoader {
    active: systemReveal.alive
    SystemPanel { reveal: systemReveal }
  }
  IpcHandler {
    target: "system"
    function toggle(): void { Sys.toggle() }
  }

  // a timer's time is up (its row in the menu and the lock screen say so themselves)
  Reveal {
    id: ringReveal
    open: Chrono.ringing !== null && !Lock.wanted
          && !(Menus.open && Menus.scope === "timer" && Menus.query === "")
    waits: true
  }
  LazyLoader {
    active: ringReveal.alive
    TimerRing { reveal: ringReveal }
  }
  IpcHandler {
    target: "timer"
    function toggle(): void { Chrono.toggle() }
    function start(text: string): bool { return Chrono.start(text) }
    function stop(): void { Chrono.stopRinging() }
    // running or ringing, or a contest: idle-sleep.sh waits with suspending
    function busy(): bool { return Chrono.busy }
  }

  // screenshots: the frozen screen to pick from (one per monitor), then the
  // preview card; the editor to draw on one
  Variants {
    model: Shot.picking ? Quickshell.screens : []
    ShotOverlay {}
  }
  Reveal { id: shotReveal; open: Shot.previewing; waits: true }
  LazyLoader {
    active: shotReveal.alive
    ShotPreview { reveal: shotReveal }
  }

  Reveal { id: editReveal; open: Shot.editing; waits: true }
  LazyLoader {
    active: editReveal.alive
    ShotEditor { reveal: editReveal }
  }

  // the screen recorder: the frame around what's being recorded
  LazyLoader {
    active: Record.running && Record.info !== null && !Record.info.whole
    RecordFrame {}
  }
  IpcHandler {
    target: "record"
    function toggle(): void { Record.toggle() }
    function stop(): void { Record.stop() }
    function pause(): void { Record.togglePause() }
    function state(): string { return !Record.running ? "off" : Record.paused ? "paused" : Record.time }
  }

  IpcHandler {
    target: "shot"
    function take(): void { Shot.take(false) }
  }

  // screen sharing: an app asks what it can have (scripts/share.sh)
  Reveal {
    id: shareReveal
    open: Share.open
    waits: true
    enterDuration: Theme.dur.panel
    exitDuration: Theme.dur.panelExit
  }
  LazyLoader {
    active: shareReveal.alive
    SharePicker { reveal: shareReveal }
  }
  IpcHandler {
    target: "share"
    function ask(dir: string): string { return Share.ask(dir) }
    function asking(): string { return Share.dir }
    function drop(dir: string): void { Share.drop(dir) }
  }

  // the settings panel: toggle / unfold <wifi|bluetooth|output|input>
  IpcHandler {
    target: "settings"
    function toggle(): void { Settings.toggle() }
    function unfold(section: string): void { Settings.toggle(section) }
  }

  IpcHandler {
    target: "bar"
    function refresh(): void { Toggles.refresh() }
    function toggle(): void { Toggles.toggleBar() }
    function background(): void { Theme.toggleBarSolid() }
  }

  IpcHandler {
    target: "osd"
    function popup(text: string, value: int): void { Osd.show(text, value) }
  }

  IpcHandler {
    target: "notifs"
    function dnd(): string { return Notifs.dnd ? "true" : "false" }
    function toggleDnd(): void { Notifs.toggleDnd() }
    function setDnd(on: bool): void { Notifs.setDnd(on) }
    function panel(): void { Notifs.panelOpen = !Notifs.panelOpen }
    function clear(): void { Notifs.clearAll() }
    function dismiss(): void { Notifs.dismissLatest() }
    function restore(): void { Notifs.restore() }
  }

  // reduced motion: every animation off (kept across restarts)
  IpcHandler {
    target: "motion"
    function state(): string { return Theme.reduceMotion ? "reduced" : "full" }
    function toggle(): void { Theme.toggleMotion() }
    function reduce(on: bool): void { Theme.setReduceMotion(on) }
  }

  // caffeine from a keybind or a script
  IpcHandler {
    target: "caffeine"
    function state(): string { return Toggles.caffeine ? "true" : "false" }
    function toggle(): void { Toggles.toggleCaffeine() }
    function set(on: bool): void { Toggles.setCaffeine(on) }
  }

  // the lock screen (Lock.qml): lock / preview / locked / secure / wallpaper
  IpcHandler {
    target: "lock"
    function lock(): void { Lock.lock() }
    function preview(): void { Lock.preview(!Lock.previewing) }
    // straight from the lock: its change signal isn't reliable after an unlock
    function locked(): string { return sessionLock.locked ? "true" : "false" }
    // locked, and the compositor says so too: what lock.sh waits for
    function secure(): string { return sessionLock.locked && sessionLock.secure ? "true" : "false" }
    // another wallpaper (set-wallpaper.sh)
    function wallpaper(): void { Lock.rereadWallpaper() }
  }

  // all / clipboard / files / apps / … (the scopes in Menus.qml)
  IpcHandler {
    target: "menu"
    function toggle(mode: string): void { Menus.toggle(mode) }
    function close(): void { Menus.close() }
  }
}

