# ~/.dot — gruvbox Hyprland rice

Arch Linux · Hyprland 0.57 (Lua config) · scrolling layout · gruvbox dark everywhere.

Dotfiles are managed with **GNU stow**: every top-level folder is a "package" that
mirrors your home directory. `stow hypr` symlinks `hypr/.config/hypr` → `~/.config/hypr`,
so editing a file here edits the live config.

```
~/.dot
├── hypr/       Hyprland, hypridle, hyprlock (fallback), scripts, wallpaper → ~/.config/hypr
├── quickshell/ bar, OSD, notifications, menu, lock screen (QML)  → ~/.config/quickshell
├── ghostty/    terminal                                           → ~/.config/ghostty
├── yazi/       file manager (gruvbox flavor)                      → ~/.config/yazi
├── tmux/       tmux (prefix Alt+S)                                → ~/.tmux.conf
├── zsh/        zsh, starship prompt, syntax highlighting (a copy) → ~/.zshrc …
├── gtk/        GTK 3/4 + XWayland theme settings (nwg-look's)     → ~/.config/gtk-*/settings.ini …
├── qt/         Qt 6 theme: qt6ct with a gruvbox palette           → ~/.config/qt6ct
├── fonts/      FiraCode Nerd Font italics                         → ~/.local/share/fonts
├── spotify/    Spotify's launch flags (native Wayland)            → ~/.config/spotify-flags.conf
├── brave/      Brave's app entry: Intel graphics only, no freezes → ~/.local/share/applications
├── apps/       nvim in ghostty, as the app for text files          → ~/.local/share/applications
├── nvim/       neovim (not touched by the rice work)
├── system/     settings for /etc, copied by install.sh (not a stow package)
└── install.sh  fresh-install script: packages, stow, services, Hyprland plugins
```

---

## The layout: scrolling, in two directions

The old **dwindle** layout split the screen smaller and smaller with every window.
The **scrolling** layout never shrinks windows. Instead it lays them out side by side on
an endless horizontal **tape** that slides left and right, and **workspaces are stacked
vertically** on top of each other:

```
                 workspace 1
                      ▲   SUPER + U  /  3 fingers down
                      │
        ┌──────┐┌──────────────────────┐┌──────┐
  ◄──── │ prev ││   focused window     ││ next │ ────►
        │slice ││   95% of the screen  ││slice │
        └──────┘└──────────────────────┘└──────┘
   SUPER + H / back button          SUPER + L / forward button
   3 fingers right                  3 fingers left
                      │
                      ▼   SUPER + I  /  3 fingers up
                 workspace 3
```

- **One window** on a workspace fills the screen.
- **Every other window** is a column **95%** of the screen wide: almost full,
  but a thin slice of the next and previous window always peeks in at the edges.
- The **focused column stays centered**, so you always see a strip of the window
  on each side and know what's next. (At the ends of the tape, the first/last
  window sits centered too and you see wallpaper on the empty side: that's the "end".)
- The focused window has a gray (`#928374`) border. Unfocused ones look the same
  otherwise: not dimmed, not see-through.

### The scratchpad
The scratchpad is a normal workspace called `scratch` that sits **directly above
workspace 1** in the vertical stack (`scratch` → `1` → `2` → …). It's not an overlay:
nothing shows or gets dimmed behind it.

- ``SUPER + ` `` jumps there (it slides down from above) and back to where you were.
- `SUPER + U` on workspace 1 also goes up into it; `SUPER + I` comes back down.
- ``SUPER + SHIFT + ` `` sends a window there without following it.
- It isn't in the bar: while you're on it, no workspace number is lit.

One quirk: Hyprland can't put a named workspace in the numbered order, so leaving
the scratchpad **fades** instead of sliding. (Otherwise going *down* to 1 would
slide in from the top.)
- Columns can hold several windows stacked vertically (`SUPER + [` / `]`).

Don't like it today? **`SUPER + D` → Toggle → Layout** flips it back to dwindle (and back again).

### Overview (`SUPER + Z`)

`SUPER + Z`, or a click on the window's name in the bar, zooms out to every window of every workspace: the workspace you look at is
large, the ones above and below it are small. It's part of the shell (`OverviewSurface.qml`,
`OverviewModel.qml`, `OverviewWindow.qml`), and the keys are the usual ones:

| Keys | |
|---|---|
| `← → ↑ ↓`, `SUPER` or `Ctrl` + `H J K L` | the next column; in a stack; the workspace above / below |
| `SUPER` or `Ctrl` + `U / I`, the wheel | the workspace above / below |
| `SUPER + 1 … 5`, ``SUPER + ` `` | that workspace |
| `SUPER + SHIFT` + `J K`, `U I`, `1 … 5`, `` ` `` | take the selected window there |
| type | only the windows that fit, large; the best one is selected |
| `Tab` | the window you used before this one |
| `Enter`, click | go there. `Ctrl + Enter` brings it to the workspace you came from |
| `Del`, `SUPER + Q`, middle-click | close it |
| drag | to another workspace |
| `Esc` | clear what's typed, then close; `SUPER + Z` or a click beside the windows closes too |

The first empty workspace is there too, to put a window on. The pictures are
from when it opened, not live. A window two or more columns away from where its workspace is
scrolled to has its icon and name instead: Hyprland takes no picture of a window that's
completely off the screen. Nothing of the overview is loaded while it's closed.

### The old overview (`SUPER + SHIFT + Z`)

The plugin the overview was before; it can go once the new one has proven itself.

It comes from the [hyprland-scroll-overview](https://github.com/yayuuu/hyprland-scroll-overview)
plugin, which isn't part of Hyprland. Install it once:

```sh
sudo pacman -S --needed hyprpm
hyprpm update                     # downloads Hyprland's headers (asks for sudo)
hyprpm add https://github.com/yayuuu/hyprland-scroll-overview.git
hyprpm enable scrolloverview      # loads it now
hyprctl reload                    # applies its settings
```

After **every Hyprland update** run `hyprpm update`, or the plugin won't load
(the config skips it cleanly when it isn't loaded: `SUPER + SHIFT + Z` just says so).

It loads automatically at login (`hyprpm reload` in the autostart).
If it ever crashes Hyprland (there's an [open bug](https://github.com/yayuuu/hyprland-scroll-overview/issues/112)
about that on 0.57.2), run `hyprpm disable scrolloverview` and it stays off.

### Screen zoom (`SUPER + CTRL + wheel`)

Hold `SUPER + CTRL` and turn the wheel: up zooms the whole screen in around the
pointer, down zooms out (all the way out snaps back to normal).

It comes from the [hyprland-macos-zoom](https://github.com/aastrand/hyprland-macos-zoom)
plugin. Install it once (after the `hyprpm update` above):

```sh
hyprpm add https://github.com/aastrand/hyprland-macos-zoom.git
hyprpm enable macos-zoom
hyprctl reload
```

Same deal as the overview: it loads at login, needs `hyprpm update` after a
Hyprland update, and without it `SUPER + CTRL + wheel` does nothing special.
To remove it: `hyprpm remove hyprland-macos-zoom` (unloading resets the zoom to 1x).

---

## Keybinds

Press **`SUPER + D`** and type `keys` for a searchable list of everything below. It's generated
live from `binds.lua`, so it's never out of date.

The binds follow a few rules, so most of them can be guessed:

- **`SUPER`** goes somewhere or does the common thing.
- **`SUPER + SHIFT`** does the same, but takes the window along.
- **`H / L`** columns, **`J / K`** inside a column, **`U / I`** workspace above / below.
- Apps and window actions sit under the left hand.
- The menu toggles: the same key again closes it (see [The menu](#the-menu)).
  Of equal matches, the apps you open most come first; so do recent emoji.

They live in `hypr/.config/hypr/modules/binds.lua`. There are 5 numbered
workspaces (`MAX_WS` in `modules/helpers.lua`) plus the scratchpad.

### Moving around
| Keys | Action |
|---|---|
| `SUPER + H / L` | focus the column left / right (the tape follows) |
| `SUPER + J / K` | focus down / up inside a column |
| `SUPER + U / I` | workspace above / below (the scratchpad is above 1; stops at 5) |
| `SUPER + 1 … 5` | go to workspace 1–5 |
| `SUPER + Tab` | back to the previous workspace |
| ``SUPER + ` `` | scratchpad: jump up to it / back |
| `SUPER + Z` | overview of every window; type to find one (see [Overview](#overview-super--z)) |
| `SUPER + SHIFT + Z` | the old overview (plugin) |
| `SUPER + wheel` | workspace above / below: 1 to 5, skips the scratchpad and stops at the ends |
| `SUPER + back / forward button` (the mouse's thumb buttons, or a sideways wheel) | focus the column left / right |
| `SUPER + CTRL + wheel` | zoom the screen in / out (see [Screen zoom](#screen-zoom-super--ctrl--wheel)) |

### Touchpad (3 fingers)
| Gesture | Action |
|---|---|
| swipe left / right | next / previous window (content follows your fingers) |
| swipe up / down | change workspace |

### Moving windows
| Keys | Action |
|---|---|
| `SUPER + SHIFT + H / L` | move the column left / right |
| `SUPER + SHIFT + J / K` | move the window down / up inside its column |
| `SUPER + SHIFT + U / I` | move the window to the workspace above / below |
| `SUPER + SHIFT + back / forward button` | move the column left / right (the mouse's thumb buttons) |
| `SUPER + SHIFT + wheel` | move the window to the workspace above / below and go with it (1 to 5, skips the scratchpad) |
| `SUPER + SHIFT + 1 … 5` | move the window to workspace 1–5 |
| ``SUPER + SHIFT + ` `` | send the window to the scratchpad (without following it) |
| `SUPER + [` / `SUPER + ]` | stack into the column on the left / right, or pop back out |
| `SUPER + LMB / RMB drag` | move / resize with the mouse |

### Window state
| Keys | Action |
|---|---|
| `SUPER + Q` | close |
| `SUPER + F` | maximize (keeps the bar and gaps) |
| `SUPER + SHIFT + F` | fullscreen |
| `SUPER + O` | float / unfloat |
| `SUPER + P` | pin a floating window to every workspace |
| `SUPER + X` | center the focused column |
| `SUPER + -` / `SUPER + =` | column 5% narrower / wider |
| `SUPER + W` | every column on this workspace back to 95% wide |

New columns open 95% wide.

### Apps
| Keys | Action |
|---|---|
| `SUPER + A` | terminal (ghostty) |
| `SUPER + D` | the menu: go through it, or type to find anything (see [The menu](#the-menu)) |
| `SUPER + E` | file manager (yazi) |

### System
| Keys | Action |
|---|---|
| `SUPER + Esc` | lock screen (see [The lock screen](#the-lock-screen)) |
| `SUPER + N` / `SUPER + SHIFT + N` | dismiss / bring back a notification |
| `SUPER + Space` | switch keyboard layout us ↔ az |
| `Print` | screenshot: drag a region, click a window or the desktop → `~/Pictures/Screenshots` and the clipboard; draw on it or keep it on the clipboard only from the preview card |
| `SHIFT + Print` | record the screen; the same keys stop it → `~/Videos/Recordings` |
| volume, mic, brightness, media keys | change it and show an on-screen bar (they work on the lock screen too) |
| `SUPER + S` | the settings panel: battery and power mode, Wi-Fi, Bluetooth, sound, brightness, Spotify, and how warm the night light is (the switches, screenshots and power off are in the menu, `SUPER + D`) |

Do not disturb: right-click the notifications in the bar, or `SUPER + D` → Toggle.

---

## What's where

### `hypr/.config/hypr/`
| File | What it does |
|---|---|
| `hyprland.lua` | the entry point: just `require`s each module below, in order |
| `modules/monitors.lua` | the laptop panel, and HDMI mirroring it |
| `modules/autostart.lua` | programs started at login |
| `modules/env.lua` | environment variables |
| `modules/look.lua` | gaps, borders, opacity, shadows, blur |
| `modules/animations.lua` | window and workspace animations, on the same curves as quickshell's `Theme.qml` |
| `modules/layouts.lua` | scrolling layout settings (dwindle/master as fallbacks) |
| `modules/misc.lua` | wallpaper fallback, cursor, HDR |
| `modules/input.lua` | keyboard, mouse, touchpad and gestures |
| `modules/helpers.lua` | `bind()` and the workspace/scratchpad helpers the keybinds use (global, so `binds.lua` sees them) |
| `modules/overview.lua` | how the overview goes to a window, and the old overview plugin (`SUPER + SHIFT + Z`) |
| `modules/zoom.lua` | the screen zoom plugin |
| `modules/binds.lua` | every keybind |
| `modules/windowrules.lua` | window rules |
| `modules/layerrules.lua` | layer rules: blur behind everything quickshell draws, and no Hyprland animation on it (quickshell moves its own windows) |
| `scripts/lock.sh` | lock the screen: quickshell's lock screen, or hyprlock if that doesn't work; `lock.sh rescue` puts hyprlock up if the screen is locked with nothing to unlock it |
| `xdph.conf` | the screen sharing portal: which picker it asks with (quickshell's) |
| `hyprlock.conf` | the fallback lock screen (clock, date, password box, keyboard layout) |
| `hypridle.conf` | dim after 2 min, lock at 3, screen off at 3½, suspend at 10. Runs as a systemd service, so it comes back after a crash; after a change: `systemctl --user restart hypridle` |
| `wallpaper.png` | the wallpaper (autostart and the lock screen use it): a link to a picture in `~/Pictures/Wallpapers`, which is not in this repo; `set-wallpaper <image>` changes it |
| `scripts/osd.sh` | volume / mic / brightness keys + the on-screen bar (quickshell's OSD); `osd.sh show` for the toggles |
| `scripts/bar.sh` | restart quickshell (it reloads itself on save; this is for a crash or a new file) |
| `scripts/sunset.sh` | night light: on / off, or `sunset.sh set <2000–6000>` for a level in K (remembered in `~/.local/state/night-light`) |
| `scripts/grayscale.sh` | grayscale shader toggle |
| `scripts/idle-sleep.sh` | the suspend at 10 minutes: waits while a timer runs or rings |

### Rules worth knowing (in `modules/windowrules.lua`)
- pavucontrol, blueman, nwg-look and the Wi-Fi terminal open **floating and centered**.
- File open/save dialogs float, centered.
- Browser **picture-in-picture** floats in the bottom-right corner, pinned to every workspace.
- While anything is **fullscreen**, the screen never locks or dims (watching videos). Maximized (`SUPER + F`) doesn't count.
- **Windows are solid**, focused or not, so what you read is never on top of blurred
  wallpaper. Only Ghostty is frosted glass (`background-opacity` 0.92 /
  `background-blur` in its config), and its text stays fully solid.
- The OSD, panels and notifications are slightly see-through with **blur** behind them.

### The bar (quickshell)
The bar is solid, in gruvbox's normal background, `#282828` (`bar` in `Theme.qml`), or transparent:
`SUPER + D`, `bar background` switches it (remembered across restarts).
Each item keeps its own colour and brightens under the mouse. Text only: there are no icons in it.

- **Left**: the workspaces
  as marks (wide aqua = current, light = has windows, dark = empty, red = something wants
  attention). The aqua one glides and stretches to the next. Then the name of the window you're in. It rolls
  the way you move: sideways with `SUPER + H / L`, up or down in a stack with `SUPER + J / K`.
  Click = the overview, wheel = the column left / right, hover = the window's title; nothing on an empty workspace
  (`Columns.qml`, `Cols.qml`).
  A terminal goes by the program in it (from its title; tmux passes it on)
- **Center**: the clock. While they're in use, the stopwatch
  on its left, a contest and the next timer on its right (click = their row in the menu, right-click = pause; fainter while paused). Hover the clock = the full date
  and time with seconds, and the next event; click = the calendar.
- **Right**: `rec` while the screen is recorded, in red, gray when paused (click = stop, right-click = pause,
  hover = how long), `2 new` (only with notifications; orange = do not disturb),
  volume (wheel = ±1%, right-click = mute) and battery (brighter while plugged in; orange ≤ 30%, pulsing red ≤ 15%).
  Click the volume or the battery = the settings panel.

Hover anything for a card with the details: one card, which glides from item to item.
`SUPER + D`, `bar` hides the bar (and brings it back).

The settings panel and the notification history slide down from behind the bar.
The bar itself doesn't change when one is open.
Every movement can turn around halfway, so toggling fast never jumps.

**Screen edges** (`EdgeGuard.qml`): just under the ends of the bar, and along both edges while a
panel is open, a click doesn't reach the neighbouring column's slice, so it never switches columns.
With no panel open, clicking a slice still goes to that column.

**Settings panel**: `SUPER + S`, or click the volume or the battery (`SettingsPanel.qml`): what you
adjust or keep an eye on. What you only switch or start (do not disturb,
caffeine, grayscale, layout, screenshot, record, lock, shut down …) is in the menu.
- the battery: how full, how long it lasts or takes to charge, and how many watts that is; under it the power mode (`BatteryRow.qml`)
- Wi-Fi and Bluetooth, two tiles (`LinkTile.qml`): click = the networks / devices, right-click = on / off. Click a network
  to join it (a new one asks for its password; one that hides its name: "Hidden network…" at the
  bottom of the list), a device to connect or pair it; hover for
  disconnect / forget. `iwctl` and blueman are a button away.
- On a cable the Wi-Fi tile becomes Ethernet, with the link speed; click = the Wi-Fi
  networks, with Wi-Fi's on / off there.
- what a tile is connected to, and a slider's bar and number, have their colour while they're on, and are gray when off or muted
- sliders: volume (click its name = pick the output), microphone (its name = pick which one), brightness, and night light (6000 K,
  barely warm, to 2000 K; dragging it turns it on). Click a number (or right-click the row) to mute, or to turn
  night light on / off; the wheel works on all of them
- Spotify: cover, title, time, controls, a seek bar to click, and cava bars dancing behind it

**Keyboard**: ↑ ↓ (or `j` `k`, Tab) move (the highlight shows from the first arrow press). Enter
opens a row's list or picks a power mode, Space switches it on / off or mutes it. ← → (`h` `l`) change a
slider or go along the modes and the tiles; in a list ← goes back out. Esc backs out of a password first, then closes.

Click outside or press Esc to close. `qs ipc call settings toggle` (or
`unfold wifi|bluetooth|output|input`) opens it from a keybind.

**Calendar**: `SUPER + D`, `calendar`, or click the clock (`CalendarPanel.qml`, `Cal.qml`):
- from the menu, without opening it: a day and a name is a new event, and `Enter` adds it: `fri 15:00 dentist`,
  `24 dec presents`, `tomorrow 9:30 call`, `every tue 18:00 gym` (every week). A short day name counts once there's a
  space after it. A day alone opens the calendar there, and so does an event's name
- a dot per event on each day; click a day for its events. Wheel = month, right-click = the
  whole year (click a month to open it), middle-click = today
- the `+` next to the chosen day adds one: type `15:00 dentist` and Enter (no time = all day), once or
  every week, month or year. Click an event to edit it, hover it to delete it; a repeating
  one can go for one day only
- a notification comes 10 minutes before, or at 9:00 for an all-day event. What came up
  while the laptop was off or asleep is told when it's back
- **keyboard**: arrows (or `h` `j` `k` `l`) = day / week, PgUp / PgDn = month, `T` = today, `Y` = year,
  Enter = add. Tab = the day's events (Enter edits, `Del` deletes); while typing, Tab = how often
- it's all in `~/.local/share/calendar/events.txt`, one line per event (not in this repo, and
  not synced anywhere); the format is at the top of `calendar.js`. Deleted ones go to `trash.txt` there

**Timer and stopwatch**: a list in the menu: `SUPER + D`, `timer` (`Chrono.qml`, and `clocks` in `Menus.qml`):
- type `10`, `1:30`, `90s` or `1h 20m`, with a name if you like (`20 pasta`), and Enter; or pick a
  length. As many at once as you want, each with its time in the list
- when the time is up a card comes down under the clock, over fullscreen too, and on the lock
  screen (Esc on the empty password stops it there). It rings for two minutes, do not disturb
  or not; the card stays until you answer it: five minutes more, or stop. `SUPER + D`, `timer` stops it too
- the laptop doesn't suspend by itself while a timer runs (the screen still locks and turns
  off). If it slept anyway (lid closed), the timer rings when it's back
- stopwatch: rows to start, pause, lap (the fastest in green) and reset
- on a timer: Enter or a click = pause / go on (or stop it, when the time is up), `+` = a minute more,
  `Del` or its × = remove. Starting one closes the menu, the rest leaves it open
- `qs ipc call timer start "10 tea"` starts one from a script. They survive a restart of
  quickshell, not a reboot

**System panel**: `SUPER + D`, `system` (`SystemPanel.qml`, `Sys.qml`):
- processor, memory and temperature with the last minute as bars, and the disk. Yellow or red
  when it's too much. Click processor or memory to sort the apps by it
- the NVIDIA card: asleep, or awake (it uses battery then) and how busy
- the busiest apps, a browser counted with all its tabs. Hover one and click × to close it (it
  asks first); one that won't go within four seconds can be forced. What the session needs
  (Hyprland, quickshell …) has no ×. The rows stay put while the mouse is on them
- how many updates are waiting, from the repos and the AUR (it asks at most every three hours);
  click = `paru` in a terminal
- it only measures while it's open (`scripts/system.py`). **Keyboard**: ↑ ↓ ← →, Enter; `Del` on an app closes it

**Notifications** pop up top-right under the bar (newest on top) and stay in the
history: the bar shows how many (click = the history panel,
right-click = do not disturb). Only what matters has a colour: critical ones a red edge and title;
low ones are dimmed. Two lines of the text, all of it under the mouse, which also keeps a popup from leaving. Click a notification for the app's own action,
right-click or × to dismiss it. In the history, several from one app share a heading: click it for all of
them, × clears them. The newest 50 are kept on disk, so they survive a restart. Do not disturb keeps everything quiet except
critical ones (low battery). `qs ipc call notifs panel` opens the panel from a keybind.

**Screenshots**: `Print` freezes the screen: drag a region, click a window (the aqua border
glides to the one under the mouse) or click the desktop for the whole screen. A preview card
slides in at the bottom right: click opens the shot, drag it into an app, draw on it (the
pencil), or press the bin for clipboard only: the file goes, the picture stays copied. It goes
away by itself, but not while the pointer is on it: the × in its corner, or a right-click, closes it.

**Drawing on a screenshot**: the pencil on the preview card. It saves a second file,
`…-edited.png`; the first one stays (the bin removes both). Arrow `A`, box `R`, pen `P`, marker `H`,
text `T`, blur `B`, numbers `N`, move `V`; `1`-`9` the colour, `[` `]` or the wheel the size,
`Shift` straight or square, `Ctrl + Z` / `Ctrl + Shift + Z` undo / redo, right-click deletes a
mark, `Enter` copies and saves, `Esc` goes back to the card (twice, if you drew something).

**Recording the screen**: `SHIFT + Print`, then pick a region, a window's place or the
whole screen, as for a screenshot. While picking, `S` is the computer's sound and `M` the
microphone (remembered). While it records, a red dot and the time are in the bar: click = stop,
right-click = pause. A red frame marks a region, and the screen doesn't dim, lock or sleep by
itself. The video goes to `~/Videos/Recordings` and is copied as a file, ready to paste. The bin on the
card is clipboard only here too: the video moves to `~/.cache/qs-recordings`, where it can still be
pasted until the next recording or the next boot. It
records a fixed part of the screen: it doesn't follow a window you move. The recorder is
`gpu-screen-recorder` (`scripts/record.sh`), on its own: restarting quickshell doesn't stop it.

**Sharing the screen**: when an app asks (a call in the browser, OBS), the picker drops down from
behind the bar: the whole screen or a part of it, a window, or a workspace, each with its picture
(the selected window's is live). Click one, or arrows / `H J K L` and `Enter`; `Tab` or `1`-`3`
change the tab, `Esc` cancels. "Part of the screen" is picked like a screenshot. `R` turns off
"remember", which is on every time: the app may ask for the same thing again and get it without the
picker. Browsers need it: they ask twice for every share (their own preview, then the real thing), and
without it the picker opens twice. The portal
runs `scripts/share.sh`, which asks quickshell (`Share.qml`), or opens Hyprland's own picker if
quickshell isn't running. To go back to that one for good, remove the line in `hypr/.config/hypr/xdph.conf` and run
`systemctl --user restart xdg-desktop-portal-hyprland`.

It's QML in `quickshell/.config/quickshell/`. `Theme.qml` has every colour, size and duration;
the shared pieces are `Button`, `PanelRow`, `Slider`, `Card`, `Icon`, `Label` …, `Reveal.qml`
(opening and closing) and `DropPanel.qml` (the window of the panels). Quickshell
reloads itself when you save a file; if it doesn't notice, run `scripts/bar.sh`.
Volume, battery, workspaces and Spotify come straight from PipeWire, UPower, Hyprland
and MPRIS; the toggles are rechecked when a script runs `qs ipc call bar refresh`.

Everything is quickshell now: the bar, OSD, notifications, the lock screen, the menu (`emoji.txt` is
rofi-emoji's list) and the settings panel. Waybar, mako and rofi were removed
(tag `pre-cleanup` has them).

**Contest mode**: `SUPER + D`, `contest` and a space: a form with when it starts, how long it is and the site.
`↑` `↓`, `Tab` or `Enter` go from line to line, `←` `→` pick a usual value, typing replaces it; `Enter` twice on
"Start now". It's meant to stay, and it's part of the shell itself, not a file of its own:
- until the time is up the whole computer only reaches the contest's site and cp-algorithms. sudo and
  every other way to admin rights are paused too, and do not disturb is on
- **starts**: now, `18:35` (the next time it's that late) or `+20` (minutes from now). A planned one is next to the
  clock, says so 5 minutes before, and starts by itself, also after a reboot; if the laptop slept or was off then, for
  what's left. Up to 3 can be planned; they're listed below the form, `Enter` on one changes it, until its time comes
- **length**: `2h 30m`, `2:30` or `150` minutes, 6 hours at most
- **site**: one judge, Codeforces unless you pick another: by name (`atcoder`), or an address like `some.site.com`. It
  can't be changed once it's on. It has to answer over https; AI, search and social sites are refused (the form says so
  right away)
- **nothing ends it early**, a reboot doesn't either. Log in to the judges first, and finish what runs as root
- what's left is next to the clock; hover it for when it ends
- the part that blocks is a system service that isn't in this repo, so a fresh install doesn't
  have it: the menu says so then

### The menu
What has no key of its own (the calendar, timers, the system panel, the notification history, emoji,
templates, caffeine, night light, the bar) is found here: `SUPER + D` and its name.

`SUPER + D` opens it, in the middle of the screen (after Omarchy's menu). Each row opens a smaller list:

| Row | Inside |
|---|---|
| Apps | the ones you use most first |
| Files | the ones you opened last first |
| Clipboard | the history |
| Emoji | a grid, the ones you used last first |
| Templates | pieces of code you kept (`Ctrl + T` in the clipboard) |
| Capture | screenshot, recording |
| Timer | the timers, the stopwatch |
| Toggle | contest mode, night light, caffeine, do not disturb, bar, bar background, layout, grayscale, power mode (power saver, balanced, performance), wallpaper |
| Panels | settings, Wi-Fi, Bluetooth, sound, calendar, system, notifications, and the keybinds: every key, `Enter` does what it does |
| Power | lock, suspend, log out, reboot, shut down |

Or just type: that searches everything in all of them, the best match on top, six at most, with the
list it's from on the right:

- **apps**: `Enter` goes to one that's already open, `Ctrl + Enter` opens a new window
- **open windows**, by their title
- **panels, toggles, power, screenshot, recording** (`wifi`, `night`, `restart`): suspend, log out,
  reboot and shut down want `Enter` twice
- **window commands** (`fullscreen`, `float`, `close`)
- **files and folders** of your home folder: `Enter` opens (text in nvim, a folder in yazi, the rest in
  its app), `Ctrl + Enter` shows it in its folder. What you opened comes first, the last one on
  top: nvim's history and the desktop's list of recent files say what that was (`scripts/opened.lua`).
  Files of a code project you never opened only show from four letters of their name on. Hidden files
  aren't searched unless you opened them, `node_modules` never (`scripts/files.sh`)
- **templates** by their title, and a line of **emoji** (`← →` picks one) for the name of one (`heart`)
  or when nothing else fits
- **events** by their name, and a day (`fri 15:00 dentist`) to add one: see Calendar
- **sums** (`12*37`, `2^20`; `Enter` copies) and **timers** (`10m tea`)
- the **web**, when nothing else fits, or `web …`

**Wallpaper** (in Toggle, or `wallpaper`) lists the pictures in `~/Pictures/Wallpapers`, each shown on the right. `Enter` sets
one for good, the lock screen too (`set-wallpaper.sh`); `Ctrl + Enter` does and leaves the menu open, to try another.

When there's something to see of the selected row, a second half on the right shows it (`PreviewPart.qml`,
`scripts/preview.sh`; in a search a moment after you stop typing): a picture, a frame of a video, a PDF's first page, the start of a text, what's in a folder, all of a
copied text, or a template (coloured as in nvim: `code.js`). The keys that work on it are below it. Windows have none: asking
Hyprland for the picture of one that has just closed takes the whole shell down.

It learns: what you chose for `br` comes first for `br` from then on.

When nothing fits it guesses (`near.js`), with the web below: letters left out (`ghsty`), then typos
(`brvae`), one mistake from four letters on and two from eight (files: from five letters on). A few apps nobody opens (`junk` in
`Menus.qml`) are only found by their whole name, or in `app `.

| Key | |
|---|---|
| `↑ ↓`, `Ctrl + J / K` | move |
| `→` | open the list; while typing: take the gray rest of the name |
| `Ctrl + 1 … 9` | open that one (hold `Ctrl` to see the numbers) |
| `Tab` | only this kind of thing, for what's typed |
| `Ctrl + D / U` | more of a long preview, and back up |
| `←` or `Backspace` on an empty line, `Shift + Tab` | back |
| `Esc` | clear the line, then close |

A kind's word and a space does the same as `Tab`: `app `, `win `, `file `, `clip `, `temp `, `emoji `, `keys `.
The clipboard history (`clip `) is only searched there, never in a search for everything; `Ctrl + T` moves
a text to the templates, `Del` deletes a template. In `keys`, `Enter` does what the key does.

It is always loaded and only hidden, so you can type from the first moment; it fades in where it is. What it finds is in `Menus.qml` (`things`,
`everything()`), how it looks in `Search.qml`.

### The lock screen
`SUPER + Esc`, hypridle (after 3 minutes, and before sleep) and the menu's
Lock all run `scripts/lock.sh`, which locks with quickshell's lock screen
(`Lock.qml` + `LockSurface.qml`), or with hyprlock if quickshell isn't running, is
frozen or doesn't get the lock. The laptop doesn't go to sleep before the screen is locked.

- The wallpaper on screen right now (asked from awww at each lock, so one you are trying
  out shows too), sharp and whole. Everything else is small, in the two lower corners.
- Bottom left: the clock and the date. Typing turns the date into the password, a square per
  character, with the keyboard layout after it (`SUPER + Space` switches it). The same line says
  "Caps Lock is on", "wrong password" in red with a shake and how many tries so far, and PAM's own
  messages (e.g. faillock's "account locked" after too many wrong passwords).
- Above the clock: the song, when Spotify is open, or a timer that rings. With the mouse in that corner they
  show their controls: back · pause · next, or 5 more minutes · stop.
- Bottom right: notifications waiting, and the battery; the volume / brightness / toggles while you press
  those keys (they and the media keys keep working while locked). With the mouse in that corner:
  suspend · reboot · shut down (click twice).
- Keys: Enter checks the password, Backspace erases a character,
  `Ctrl + Backspace` / `Ctrl + U` / Esc the whole thing. Esc with nothing typed stops a ringing timer.

The password is checked by PAM's `login` service, the same rules hyprlock used.

**Try it safely** with `qs ipc call lock preview`: the same screen in an ordinary
window. Enter checks your password for real (and closes it), Esc on an empty
field closes it. Nothing is locked, so nothing can go wrong.

**If it ever breaks while locked** (quickshell crashed: a red "lockscreen died"
screen), switch to a TTY with `CTRL + ALT + F2`, log in and run
`hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("hyprlock")'`, then go back with
`CTRL + ALT + F1` and unlock with hyprlock. (`misc.allow_session_lock_restore`
in `misc.lua` is what lets hyprlock take over.) A quickshell *reload* while
locked keeps the lock, as long as the lock stays the first thing in `shell.qml`; if it
ever gets lost, hyprlock comes up by itself.

### Terminal side
- **zsh** keeps 50k lines of history shared between terminals, has tab completion
  with a menu, and fzf: `Ctrl-R` history search, `Ctrl-T` file search, `Alt-C` jump to a folder.
- **tmux**: prefix `Alt+S`, `v`/`f` split, `Alt+H/J/K/L` move between panes, windows
  numbered from 1, no Esc delay (so Esc in nvim is instant), true colour. No status
  bar: the active pane has the gray border, the others bg1. No plugins.
- **starship**: the Arch logo is yellow, orange after a failed command; the folder is on the right.
- **ghostty**: padding around the text, mouse hides while typing.

---

## The palette

Everything uses gruvbox dark. If you add something, pick from here:

| | dark | bright |
|---|---|---|
| background | `#1d2021` `#282828` | `#3c3836` `#504945` `#665c54` |
| text | `#ebdbb2` | `#fbf1c7` (muted: `#928374` `#a89984`) |
| red | `#cc241d` | `#fb4934` |
| green | `#98971a` | `#b8bb26` |
| yellow | `#d79921` | `#fabd2f` |
| blue | `#458588` | `#83a598` |
| purple | `#b16286` | `#d3869b` |
| aqua | `#689d6a` | `#8ec07c` |
| orange | `#d65d0e` | `#fe8019` |

Window borders are gruvbox gray: `#928374` on the focused window, `#3c3836` on the rest.

What the colours mean, so new things fit in:
- **aqua**: the accent: what's active, selected or focused (the current workspace,
  the keyboard outline, the password field while typing), and the prompt's folder
- **red**: something's wrong or can't be undone (a wrong password, a critical battery, "Sure?")
- **yellow**: a warning (a low battery), and the prompt's Arch logo
- **green**: it worked (unlocked, a screenshot saved)

Besides that, every feature has a hue of its own, for its number, slider and tile
(`hue` in `Theme.qml`):

| Hue | Features |
|---|---|
| purple | clock, night light, memory, the templates |
| yellow | volume, caffeine, the clipboard, contest mode |
| blue | Bluetooth, the balanced profile, processor, the keybinds |
| aqua | microphone, notifications, layout, apps |
| orange | brightness, Spotify, do not disturb, the performance profile, temperature, the emoji |
| green | battery, Wi-Fi, the power saver profile, disk |
| red | shutting down, recording |

**Icons** only where they're the only label (the × and the arrows, the player, the drawing tools, the
pop-up of the volume and brightness keys) or a picture you look for (apps and windows, a notification's
sender). Never next to a word that says the same.

The dark shade is the resting one, the bright shade is for hover and "on". Cards are `#282828`
at 92% with blur behind them and a quiet `#3c3836` edge; what sits on a card steps up one
background shade per level. Corners are square, like the windows.

---

## Tweaking

Windows and the layout: in `hypr/.config/hypr/modules/` (see "What's where"). Hyprland reloads automatically when you save.
If something's wrong, a red bar at the top shows the error and line number.

| I want… | Change |
|---|---|
| wider/narrower windows | `scrolling.column_width` and `explicit_column_widths` (both 0.95), (`SUPER + -` / `=` nudge one window) |
| no strips of neighbours, just fit the window | `scrolling.focus_fit_method = 1` |
| bigger / no gaps | `general.gaps_in` / `gaps_out` |
| darken unfocused windows | `decoration.dim_inactive = true`, and `dim_strength` (0.04 is a little) |
| more / less see-through windows | `decoration.active_opacity` / `inactive_opacity` (both 1 = solid) |
| more / less see-through terminal | `background-opacity` in `ghostty/.config/ghostty/config` (0.92) |
| stronger / softer frosted blur | `decoration.blur.size` (10) / `passes` (2) |
| a different border | `general.col.active_border` |
| horizontal workspace animation again | `workspaces` animation style `"slidefade 20%"`, gesture `direction = "horizontal"` |
| dwindle permanently | `general.layout = "dwindle"` |
| faster / slower window animations | `speed` in `animations.lua` (in 100 ms: 2.4 = 240 ms) |

The bar, panels, search, notifications and lock screen: in `quickshell/.config/quickshell/Theme.qml`.

| I want… | Change |
|---|---|
| another colour for one feature | its line in `hue` |
| another accent | `accent` and `accentDim` |
| faster / slower animations | `dur` (ms); how they move is `ease` |
| no animations | `qs ipc call motion toggle` (remembered; quickshell only, not Hyprland's windows) |
| bigger / smaller text and icons | `textXs` 11 … `display` 28 |
| more / less space | `sp` (2, 4, 8, 12, 16, 24) |
| rounded corners | `radius`, `radiusSm` |

Every keybind is a `bind(keys, action, "description")` line; the description is what
the `keys` list shows. To validate a change before saving it, run the snippet with
`hyprctl eval '...'`. It errors out on unknown options instead of applying them.

---

## Undoing the rice

The rice was built on a branch called `rice` and then merged into `main`.
Four tags mark the important points:

| Tag | What it is |
|---|---|
| `pre-rice` | exactly how things were before the rice |
| `rice-v1` | the first big overhaul |
| `rice-final` | the merge into `main` |
| `rice-end` | the very last rice commit (the 95% width tweak) |

```sh
# undo all the rice work, keeping history (safe, and itself reversible)
git -C ~/.dot revert --no-edit pre-rice..rice-end
hyprctl reload

# or just look at the old version of a file
git -C ~/.dot show pre-rice:hypr/.config/hypr/hyprland.lua
```

There's also a full tarball from before any changes:
`~/dotfiles-backup-pre-rice-2026-12-15.tar.gz`.

### Undoing quickshell

Waybar, mako and rofi were removed after the move (the fallback switch with them).
To get the fallback back, revert the clean-up: the tag `pre-cleanup` is the last commit
that still had them, and `pre-quickshell` the last one before quickshell:

```sh
git -C ~/.dot diff pre-cleanup -- hypr/        # what the clean-up removed
git -C ~/.dot revert --no-edit cleanup   # bring the fallback back (then: cd ~/.dot && stow waybar mako rofi)
```

### Undoing the Dec 21 clean-up and the quickshell lock screen

Tag `pre-review` is everything just before; `review` is the last commit of it.
Each part is its own commit (`git -C ~/.dot log pre-review..review`), so one part
can be reverted on its own:

```sh
git -C ~/.dot log --oneline pre-review..review     # the commits
git -C ~/.dot revert --no-edit <commit>            # undo one of them
git -C ~/.dot revert --no-edit pre-review..review  # undo all of it
```

To go back to hyprlock alone without reverting anything, make `scripts/lock.sh`
just `exec hyprlock`.

### Undoing the Dec 22 redesign

The new look of everything quickshell draws, and Hyprland's animations to match. Tag
`pre-redesign` is everything just before, `redesign-done` the last commit of it, and
each stage is its own commit:

```sh
git -C ~/.dot log --oneline pre-redesign..redesign-done            # the commits
git -C ~/.dot revert --no-edit pre-redesign..redesign-done         # undo all of it
hyprctl reload && ~/.config/hypr/scripts/bar.sh
```

---

## Fresh install

Install Arch with `archinstall` first: the desktop profile with Hyprland, the
"All open-source" graphics driver, `ly` as the greeter, and the ISO's network configuration
rather than NetworkManager (Wi-Fi here is iwd, and the settings panel talks to it). Add the
noto fonts under additional packages (`noto-fonts-emoji` is what the emoji search draws
with). The script counts on all of that and only installs the rest. Then:

```sh
git clone https://github.com/OmarAlimammad/.dot ~/.dot && ~/.dot/install.sh
```

Reboot when it's done. It installs the packages (and paru, from the AUR, if it's missing), removes kitty,
dolphin, dunst and wofi (the Hyprland profile brings them) and mako, links every
package with stow (anything already in the way is moved to `~/.dot-backup-<date>/`
first), sets the GTK and Qt themes and fonts, makes Brave the app for videos and
music and nvim the one for text, makes zsh the login shell, copies
`system/etc` to `/etc` (right Alt types c, the power button, iwd, SysRq off), enables iwd,
Bluetooth, power profiles, keyd and the weekly SSD trim, and installs the Hyprland plugins with hyprpm:
the overview and the screen zoom.
It's safe to run again: plugins that are already there are left as they are, and a plugin that
fails to build doesn't stop the rest.

### Notes
- The laptop has Intel + NVIDIA graphics. Hyprland runs on Intel, which the screen is
  wired to, and so does video decoding (`intel-media-driver`). `modules/env.lua` points
  X11 OpenGL at the NVIDIA card; `prime-run <app>` runs a whole app on it.
- Changing environment variables in `modules/env.lua` only takes effect after logging out and back in.
