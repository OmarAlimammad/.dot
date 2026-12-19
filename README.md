# ~/.dot — gruvbox Hyprland rice

Arch Linux · Hyprland 0.57 (Lua config) · scrolling layout · gruvbox dark everywhere.

Dotfiles are managed with **GNU stow**: every top-level folder is a "package" that
mirrors your home directory. `stow hypr` symlinks `hypr/.config/hypr` → `~/.config/hypr`,
so editing a file here edits the live config.

```
~/.dot
├── hypr/      Hyprland, hyprlock, hypridle, helper scripts   → ~/.config/hypr
├── waybar/    status bar (config.jsonc, style.css, media.sh) → ~/.config/waybar
├── mako/      notifications + on-screen volume/brightness    → ~/.config/mako
├── rofi/      launcher / menus theme                         → ~/.config/rofi
├── ghostty/   terminal                                       → ~/.config/ghostty
├── yazi/      file manager (gruvbox flavor)                  → ~/.config/yazi
├── tmux/      tmux (prefix Alt+S)                            → ~/.tmux.conf
├── zsh/       zsh, starship prompt, syntax highlighting      → ~/.zshrc …
├── nvim/      neovim (not touched by the rice work)
└── install.sh fresh-install script: packages + stow
```

---

## The layout: scrolling, in two directions

The old **dwindle** layout split the screen smaller and smaller with every window.
The **scrolling** layout never shrinks windows. Instead it lays them out side by side on
an endless horizontal **tape** that slides left and right, and **workspaces are stacked
vertically** on top of each other:

```
                 workspace 1
                      ▲   SUPER + CTRL + K  /  3 fingers down
                      │
        ┌──────┐┌──────────────────────┐┌──────┐
  ◄──── │ prev ││   focused window     ││ next │ ────►
        │slice ││   95% of the screen  ││slice │
        └──────┘└──────────────────────┘└──────┘
   SUPER + H / wheel up             SUPER + L / wheel down
   3 fingers right                  3 fingers left
                      │
                      ▼   SUPER + CTRL + J  /  3 fingers up
                 workspace 3
```

- **One window** on a workspace fills the screen.
- **Every other window** is a column **95%** of the screen wide: almost full,
  but a thin slice of the next and previous window always peeks in at the edges.
- The **focused column stays centered**, so you always see a strip of the window
  on each side and know what's next. (At the ends of the tape, the first/last
  window sits centered too and you see wallpaper on the empty side: that's the "end".)
- The focused window has a gray (`#928374`) border; unfocused ones are not darkened.

### The scratchpad
The scratchpad is a normal workspace called `scratch` that sits **directly above
workspace 1** in the vertical stack (`scratch` → `1` → `2` → …). It's not an overlay:
nothing shows or gets dimmed behind it.

- ``SUPER + ` `` jumps there (it slides down from above) and back to where you were.
- `SUPER + CTRL + K` on workspace 1 also goes up into it; `SUPER + CTRL + J` comes back down.
- ``SUPER + SHIFT + ` `` sends a window there without following it.
- In Waybar it's the **Arch logo**, always first in the bar.

One quirk: Hyprland can't put a named workspace in the numbered order, so leaving
the scratchpad **fades** instead of sliding. (Otherwise going *down* to 1 would
slide in from the top.)
- Columns can hold several windows stacked vertically (`SUPER + [` / `]`).

Don't like it today? **`SUPER + S`, then `T`** flips the layout back to dwindle (and back again).

### Overview (`SUPER + Z`)

`SUPER + Z` zooms out to every workspace at once, stacked vertically like the
workspaces themselves (niri-style). Click a window to jump to it, scroll to move
between workspaces, drag windows between workspaces, middle-click to close one,
`Esc` or `SUPER + Z` to leave.

There's always one **empty workspace at the bottom** (the one after your last
workspace with windows): drag a window onto it to give it a fresh workspace.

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
(the config skips it cleanly when it isn't loaded: `SUPER + Z` just says so).

It loads automatically at login (`hyprpm reload` in the autostart).
If it ever crashes Hyprland (there's an [open bug](https://github.com/yayuuu/hyprland-scroll-overview/issues/112)
about that on 0.57.2), run `hyprpm disable scrolloverview` and it stays off.

### Screen zoom (`SUPER + back button + wheel`)

Hold `SUPER` and the mouse's thumb **back** button, then turn the wheel: up
zooms the whole screen in around the pointer, down zooms out (all the way out
snaps back to normal). Let go of either key and the wheel is back to switching
windows.

It comes from the [hyprland-macos-zoom](https://github.com/aastrand/hyprland-macos-zoom)
plugin. Install it once (after the `hyprpm update` above):

```sh
hyprpm add https://github.com/aastrand/hyprland-macos-zoom.git
hyprpm enable macos-zoom
hyprctl reload
```

Same deal as the overview: it loads at login, needs `hyprpm update` after a
Hyprland update, and without it `SUPER + back` does nothing special.
To remove it: `hyprpm remove hyprland-macos-zoom` (unloading resets the zoom to 1x).

---

## Keybinds

Press **`SUPER + /`** for a searchable list of everything below. It's generated
live from `binds.lua`, so it's never out of date.

The binds follow a few rules, so most of them can be guessed:

- **`SUPER`** goes somewhere or does the common thing.
- **`SUPER + SHIFT`** does the same, but takes the window along.
- **`SUPER + CTRL`** moves the view only (pans the tape, walks the workspace stack).
- **`SUPER + S`, then one key** for the rarely used toggles (a hint shows the keys).
- The right hand stays on `H J K L`; apps and window actions sit under the left.

They live in `hypr/.config/hypr/modules/binds.lua`. The previous set is kept in
`modules/binds-old.lua`: to go back, change `require("binds")` to
`require("binds-old")` in `hyprland.lua`.

### Moving around
| Keys | Action |
|---|---|
| `SUPER + H / L` | focus the column left / right (the tape follows) |
| `SUPER + J / K` | focus down / up inside a column; at the bottom / top, carry on to the workspace below / above |
| `SUPER + CTRL + H / L` | pan the tape without changing focus |
| `SUPER + CTRL + J / K` | workspace below / above, straight away |
| `SUPER + 1 … 0` | go to workspace 1–10 |
| `SUPER + Tab` | back to the previous workspace |
| ``SUPER + ` `` | scratchpad: jump up to it / back |
| `SUPER + Z` | overview of all workspaces (plugin, see [Overview](#overview-super--z)) |
| `SUPER + wheel` (or sideways touchpad scroll) | previous / next window |
| `SUPER + SHIFT + wheel` | workspace below / above: only workspaces with windows, plus one empty one at the end; skips the scratchpad and stops at the ends |
| `SUPER + back button + wheel` | zoom the screen in / out (see [Screen zoom](#screen-zoom-super--back-button--wheel)) |

### Touchpad (3 fingers)
| Gesture | Action |
|---|---|
| swipe left / right | next / previous window (content follows your fingers) |
| swipe up / down | change workspace |

### Moving windows
| Keys | Action |
|---|---|
| `SUPER + SHIFT + H / L` | move the column left / right |
| `SUPER + SHIFT + J / K` | move the window down / up inside its column; at the bottom / top, to the workspace below / above |
| `SUPER + SHIFT + 1 … 0` | move the window to workspace 1–10 |
| ``SUPER + SHIFT + ` `` | send the window to the scratchpad (without following it) |
| `SUPER + [` / `SUPER + ]` | stack into the column on the left / right, or pop back out |
| `SUPER + LMB / RMB drag` | move / resize with the mouse |

### Window state
| Keys | Action |
|---|---|
| `SUPER + Q` | close |
| `SUPER + F` | maximize (keeps the bar and gaps) |
| `SUPER + SHIFT + F` | fullscreen |
| `SUPER + U` | float / unfloat |
| `SUPER + P` | pin a floating window to every workspace |
| `SUPER + C` | center the focused column |
| `SUPER + -` / `SUPER + =` | window shorter / taller (when a column holds several) |

Columns are always 95% wide; there are no width keys.

### Apps
| Keys | Action |
|---|---|
| `SUPER + Return` | terminal (ghostty) |
| `SUPER + D` | app launcher (with Gruvbox-Plus icons) |
| `SUPER + E` | file manager (yazi) |
| `SUPER + V` | clipboard history |
| `SUPER + .` | emoji picker |

### System
| Keys | Action |
|---|---|
| `SUPER + Esc` | lock screen (shows what's playing, with ⏮ ⏯ ⏭ you can click) |
| `SUPER + N` / `SUPER + SHIFT + N` | dismiss / bring back a notification |
| `SUPER + Space` | switch keyboard layout us ↔ az |
| `Print` / `SHIFT + Print` / `CTRL + Print` | screenshot region / window / screen → `~/Pictures/Screenshots` |
| volume, mic, brightness, media keys | change it and show an on-screen bar (they work on the lock screen too) |

### `SUPER + S`: the system menu
Press `SUPER + S`, let go, then press one key. A hint at the bottom of the
screen lists them; any other key (or `Esc`) closes the menu.

| Then | Action |
|---|---|
| `N` | night light |
| `C` | caffeine: stop the screen from locking / sleeping (cup in the bar turns yellow) |
| `G` | grayscale |
| `D` | do-not-disturb (or click the bell in the bar) |
| `P` | power menu (asks before reboot / shutdown / logout) |
| `T` | toggle the layout scrolling ↔ dwindle |
| `R` | reload Hyprland |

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
| `modules/animations.lua` | animation curves and animations |
| `modules/layouts.lua` | scrolling layout settings (dwindle/master as fallbacks) |
| `modules/misc.lua` | wallpaper fallback, cursor, HDR |
| `modules/input.lua` | keyboard, mouse, touchpad and gestures |
| `modules/helpers.lua` | `bind()` and the workspace/scratchpad helpers the keybinds use (global, so `binds.lua` sees them) |
| `modules/overview.lua` | the `SUPER + Z` overview plugin |
| `modules/zoom.lua` | the screen zoom plugin |
| `modules/binds.lua` | every keybind |
| `modules/binds-old.lua` | the keybinds before the Dec 2026 rewrite, kept to switch back to |
| `modules/windowrules.lua` | window rules |
| `modules/layerrules.lua` | layer rules (blur behind the bar, rofi, mako) |
| `hyprlock.conf` | lock screen (clock, date, now playing with clickable controls, password box, keyboard layout) |
| `scripts/lock-media.sh` | the now-playing text / buttons on the lock screen (Spotify only, like waybar) |
| `hypridle.conf` | dim after 2 min, lock at 3, screen off at 3½, suspend at 10 |
| `scripts/osd.sh` | volume / mic / brightness keys + the on-screen bar |
| `scripts/keybinds.sh` | the `SUPER + /` list (reads `hyprctl binds`) |
| `scripts/powermenu.sh` | the power menu (`SUPER + S`, then `P`) |
| `scripts/submap-hint.sh` | the key hint shown while the `SUPER + S` menu is open |
| `scripts/caffeine.sh` | stops/starts hypridle and tells waybar to update |
| `scripts/dnd.sh` | do-not-disturb toggle + the bell in waybar |
| `scripts/sunset.sh` | night light toggle |
| `scripts/grayscale.sh` | grayscale shader toggle |
| `scripts/battery.sh` | low-battery notification at 30% |

### Rules worth knowing (in `modules/windowrules.lua`)
- pavucontrol, blueman, nwg-look and the Wi-Fi terminal open **floating and centered**.
- File open/save dialogs float, centered.
- Browser **picture-in-picture** floats in the bottom-right corner, pinned to every workspace.
- While anything is **fullscreen**, the screen never locks or dims (watching videos).
- Windows are **frosted glass**: slightly see-through (92% focused, 88% unfocused)
  with the wallpaper blurred behind them. Ghostty does this itself
  (`background-opacity` / `background-blur` in its config) so terminal text stays
  fully solid. Fullscreen, video players, image viewers, games and PiP stay solid.
- Waybar, rofi and notifications are slightly see-through with **blur** behind them.

### Waybar
Left: the scratchpad (Arch logo), workspaces (bright = has windows, dim = empty, aqua underline = current,
red = something wants attention) and Spotify controls. Center: clock (hover for
a calendar). Right: do-not-disturb bell (click to toggle: orange crossed bell = on;
right-click brings back the last notification) · caffeine · Wi-Fi · volume · battery (yellow ≤ 30%, blinking red ≤ 15%).

### Terminal side
- **zsh** keeps 50k lines of history shared between terminals, has tab completion
  with a menu, and fzf: `Ctrl-R` history search, `Ctrl-T` file search, `Alt-C` jump to a folder.
- **tmux**: prefix `Alt+S`, `v`/`f` split, `Alt+H/J/K/L` move between panes, windows
  numbered from 1, no Esc delay (so Esc in nvim is instant), true colour.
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

---

## Tweaking

All in `hypr/.config/hypr/modules/` (see "What's where"). Hyprland reloads automatically when you save.
If something's wrong, a red bar at the top shows the error and line number.

| I want… | Change |
|---|---|
| wider/narrower windows | `scrolling.column_width` and `explicit_column_widths` (both 0.95), (`SUPER + -` / `=` nudge one window) |
| no strips of neighbours, just fit the window | `scrolling.focus_fit_method = 1` |
| bigger / no gaps | `general.gaps_in` / `gaps_out` |
| darken unfocused windows | `decoration.dim_inactive = true` (`dim_strength` sets how much) |
| more / less see-through windows | `decoration.active_opacity` (0.92) / `inactive_opacity` (0.88); `1` = solid |
| more / less see-through terminal | `background-opacity` in `ghostty/.config/ghostty/config` (0.85) |
| stronger / softer frosted blur | `decoration.blur.size` (10) / `passes` (3) |
| a different border | `general.col.active_border` |
| horizontal workspace animation again | `workspaces` animation style `"slidefade 20%"`, gesture `direction = "horizontal"` |
| dwindle permanently | `general.layout = "dwindle"` |

Every keybind is a `bind(keys, action, "description")` line; the description is what
`SUPER + /` shows. To validate a change before saving it, run the snippet with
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
hyprctl reload; pkill -SIGUSR2 waybar; makoctl reload

# or just look at the old version of a file
git -C ~/.dot show pre-rice:hypr/.config/hypr/hyprland.lua
```

There's also a full tarball from before any changes:
`~/dotfiles-backup-pre-rice-2026-12-15.tar.gz`.

---

## Fresh install

```sh
git clone <this repo> ~/.dot && cd ~/.dot && ./install.sh
```

Optional extras that the config will happily use:
- `hyprpolkitagent`: password pop-ups for apps that need root (start it in autostart)
- `wl-clip-persist`: copied text survives closing the app you copied from

### Notes
- The laptop has Intel + NVIDIA graphics. Apps run on Intel by default (better
  battery, working hardware video decode); start something on the NVIDIA card with
  `prime-run <app>` (the `minecraft` alias already does).
- Changing environment variables in `modules/env.lua` only takes effect after logging out and back in.
