--  ┌───────────────────────────────────────────────────────────┐
--  │  hyprland.lua — scrolling layout · gruvbox                │
--  │                                                           │
--  │  Palette (gruvbox dark)                                   │
--  │    bg0_h #1d2021  bg0 #282828  bg1 #3c3836  bg2 #504945   │
--  │    fg    #ebdbb2  gray #928374                            │
--  │    aqua  #689d6a / #8ec07c   yellow #d79921 / #fabd2f     │
--  │    orange #d65d0e / #fe8019  red #cc241d / #fb4934        │
--  │                                                           │
--  │  SUPER + /  shows every keybind with a description.       │
--  └───────────────────────────────────────────────────────────┘

local scripts = "~/.config/hypr/scripts/"

------------------
---- MONITORS ----
------------------

hl.monitor({
  output   = "eDP-1",
  mode     = "preferred",
  position = "auto",
  scale    = "1",
})

hl.monitor({
  output   = "HDMI-A-1",
  mode     = "preferred",
  position = "auto",
  scale    = "1",
  mirror   = "eDP-1",
})

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
  hl.exec_cmd("hypridle")
  hl.exec_cmd("waybar")
  hl.exec_cmd("mako")
  hl.exec_cmd("awww-daemon")
  -- Wait until the wallpaper daemon answers instead of racing it.
  hl.exec_cmd("for i in $(seq 50); do awww query >/dev/null 2>&1 && break; sleep 0.1; done; awww img ~/.dot/walpaper.jpg --transition-type=none")
  hl.exec_cmd(scripts .. "battery.sh")
  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")
  hl.exec_cmd("/usr/lib/xdg-desktop-portal-hyprland & /usr/lib/xdg-desktop-portal")
  -- Load hyprpm plugins (the SUPER + Z overview), then reload the config so
  -- the plugin's settings and hooks below get applied.
  hl.exec_cmd("hyprpm reload && hyprctl reload")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- Hybrid Intel + NVIDIA laptop: leave the iGPU as the default and use
-- `prime-run <app>` for the dGPU. Forcing these globally kept Brave on the
-- NVIDIA card (battery drain), and LIBVA=nvidia needs nvidia-vaapi-driver,
-- which isn't installed, so it also broke hardware video decoding.
-- hl.env("LIBVA_DRIVER_NAME", "nvidia")
-- hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")

hl.env("XCURSOR_THEME", "Simp1e-Gruvbox-Dark")
hl.env("HYPRCURSOR_THEME", "Simp1e-Gruvbox-Dark")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("HYPRSHOT_DIR", os.getenv("HOME") .. "/Pictures/Screenshots")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto") -- native Wayland for Electron apps (Vesktop)
-- GTK4 apps opt out of compositor blur by default; this lets Hyprland's
-- frosted-glass blur show behind them too (needs a re-login to apply).
hl.env("GDK_WAYLAND_DISABLE", "ext_background_effect_manager_v1")


-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
  general = {
    -- Small gaps turn scrolling columns into separate "cards" on a tape.
    gaps_in          = 2,
    gaps_out         = 4,

    border_size      = 2,

    col              = {
      -- gruvbox gray: focused window is a light gray frame, the rest fade into bg1
      active_border   = "rgba(928374ff)",
      inactive_border = "rgba(3c3836ff)",
    },

    resize_on_border = true,
    allow_tearing    = false,

    layout           = "scrolling",

    snap             = {
      enabled = true, -- floating windows snap to edges and each other
    },
  },

  decoration = {
    rounding         = 0,

    -- Slightly see-through windows; the blur below keeps text readable.
    -- Fullscreen stays solid, and video/images/games are excluded by a rule.
    active_opacity     = 0.92,
    inactive_opacity   = 0.88,
    fullscreen_opacity = 1,

    -- Unfocused windows are not darkened (set true to dim them).
    dim_inactive     = false,
    dim_strength     = 0.08,

    shadow           = {
      enabled        = true,
      range          = 12,
      render_power   = 3,
      color          = "rgba(1d2021ee)",
      color_inactive = "rgba(1d202166)",
    },

    -- Frosted glass: the wallpaper behind windows, the bar, rofi and
    -- notifications is blurred into soft colour instead of showing through sharp.
    blur             = {
      enabled  = true,
      size     = 10,
      passes   = 3,
      noise    = 0.02,
      vibrancy = 0.2,
    },
  },

  animations = {
    enabled = true,
  },
})

-- Curves
-- Entrances decelerate (fast start, soft landing); exits accelerate (get out of the way).
hl.curve("linear",       { type = "bezier", points = { { 0, 0 },    { 1, 1 } } })
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeOutExpo",  { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("emphDecel",    { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("emphAccel",    { type = "bezier", points = { { 0.3, 0 },  { 0.8, 0.15 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })

-- Springs: physical motion that settles naturally and stays smooth when interrupted
-- (e.g. dragging/resizing, or retiling mid-animation).
hl.curve("snappy", { type = "spring", mass = 1, stiffness = 300, damping = 30 })   -- critically damped, no bounce
hl.curve("bouncy", { type = "spring", mass = 1, stiffness = 260, damping = 24 })   -- tiny overshoot for pop-in

-- Animations
hl.animation({ leaf = "global",           enabled = true, speed = 6,   bezier = "easeOutQuint" })

-- Windows: spring for move/resize/retile, springy pop on open, quick accelerating exit
hl.animation({ leaf = "windows",          enabled = true, speed = 5,   spring = "snappy" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 4.5, spring = "bouncy",       style = "popin 85%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 2,   bezier = "emphAccel",    style = "popin 90%" })

-- Fades
hl.animation({ leaf = "fadeIn",           enabled = true, speed = 2,   bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",          enabled = true, speed = 1.6, bezier = "almostLinear" })
hl.animation({ leaf = "fade",             enabled = true, speed = 3,   bezier = "easeOutQuint" })

-- Borders: gentle colour transition on focus change
hl.animation({ leaf = "border",           enabled = true, speed = 4,   bezier = "easeOutQuint" })

-- Layers (bar, launcher, notifications)
hl.animation({ leaf = "layersIn",         enabled = true, speed = 3.5, bezier = "emphDecel",    style = "slide" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 1.8, bezier = "emphAccel",    style = "fade" })
hl.animation({ leaf = "fadeLayersIn",     enabled = true, speed = 2,   bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut",    enabled = true, speed = 1.5, bezier = "almostLinear" })

-- Workspaces stack vertically (windows scroll horizontally, workspaces go up/down),
-- with a 20% fade-trail so it doesn't feel like a hard pan
hl.animation({ leaf = "workspaces",       enabled = true, speed = 4,   bezier = "easeOutExpo",  style = "slidefadevert 20%" })
-- (The scratchpad is a normal workspace above workspace 1, so it uses the
--  vertical workspace slide too. This only affects special workspaces.)
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3.5, bezier = "emphDecel",    style = "slidefadevert 20%" })

hl.animation({ leaf = "zoomFactor",       enabled = true, speed = 7,   bezier = "easeOutQuint" })


-----------------
---- LAYOUTS ----
-----------------

-- Scrolling: windows are columns on an endless horizontal tape.
-- A lone window fills the screen. Otherwise every column is 95% wide and the
-- focused one is kept centered, so a thin slice of each neighbour peeks in
-- on both sides (at the tape ends you see a slice of wallpaper instead).
hl.config({
  scrolling = {
    fullscreen_on_one_column = true,
    column_width             = 0.95,
    explicit_column_widths   = "0.95",                   -- one width, no cycling
    focus_fit_method         = 0,                        -- 0 = keep focused column centered, 1 = just fit it
    follow_focus             = 1,
    wrap_focus               = false,                    -- the tape has ends: no jumping around
    wrap_swapcol             = false,
  },

  -- dwindle stays configured so SUPER + T can switch back any time.
  dwindle = {
    preserve_split = true,
  },

  master = {
    new_status = "master",
  },
})


----------------
----  MISC  ----
----------------

hl.config({
  misc = {
    force_default_wallpaper = 0,      -- no anime mascot flash before awww loads
    disable_hyprland_logo   = true,
    background_color        = "rgb(1d2021)",
  },

  cursor = {
    hide_on_key_press = true,
  },

  render = {
    -- Don't switch the monitor to HDR when a fullscreen app (e.g. browser) requests it.
    -- The laptop panel is SDR: auto-HDR causes a black flash (modeset) and a very dim image.
    cm_auto_hdr = 0,
  },
})


---------------
---- INPUT ----
---------------

hl.config({
  input = {
    kb_layout    = "us,az",
    kb_variant   = "",
    kb_model     = "",
    kb_options   = "ctrl:nocaps,grp:win_space_toggle",
    kb_rules     = "",

    follow_mouse = 1,

    sensitivity  = 0, -- -1.0 - 1.0, 0 means no modification.

    touchpad     = {
      natural_scroll = true,
    },
  },
})

-- Touchpad, matching the layout's two axes:
--   3 fingers up/down     → switch workspace (they're stacked vertically)
--   3 fingers left/right  → move between windows on the tape
--                           (content follows your fingers, like natural scrolling)
hl.gesture({
  fingers   = 3,
  direction = "vertical",
  action    = "workspace",
})

hl.gesture({
  fingers   = 3,
  direction = "left",
  action    = function() hl.dispatch(hl.dsp.focus({ direction = "right" })) end,
})

hl.gesture({
  fingers   = 3,
  direction = "right",
  action    = function() hl.dispatch(hl.dsp.focus({ direction = "left" })) end,
})


---------------------
---- KEYBINDINGS ----
---------------------

-- The binds themselves are in binds.lua; this section holds the helpers they
-- use. To go back to the previous set, point BINDS at "binds-old.lua" and
-- reload (hyprctl reload). If the file fails to load, the old set is used.
local BINDS = "binds.lua"

local confdir = os.getenv("HOME") .. "/.config/hypr/"
local mainMod = "SUPER"

local function bind(keys, action, desc, opts)
  opts = opts or {}
  opts.description = desc
  return hl.bind(keys, action, opts)
end

-- Some keys do different things in the scrolling and dwindle layouts.
local function is_scrolling()
  local ws = hl.get_active_workspace()
  local layout = ws and ws.tiled_layout or hl.get_config("general.layout")
  return layout == "scrolling"
end

local function by_layout(scrolling_dsp, other_dsp)
  return function()
    hl.dispatch(is_scrolling() and scrolling_dsp or other_dsp)
  end
end

local function notify(title, body)
  hl.dispatch(hl.dsp.exec_cmd(
    "notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd '" .. title .. "' '" .. body .. "'"))
end

-- Escape hatch: flip between scrolling and dwindle
local function toggle_layout()
  local next_layout = is_scrolling() and "dwindle" or "scrolling"
  hl.config({ general = { layout = next_layout } })
  notify("Layout", next_layout)
end

-- Workspaces are stacked vertically, with the scratchpad directly above 1:
--
--     scratch   (SUPER + `)
--     1
--     2 …
--
-- Hyprland 0.57 can't place a named workspace in the numeric order, so any switch
-- involving "scratch" would slide in from the top, even when going *down* to 1.
-- So: entering scratch slides down from above (correct), leaving it fades.
local SCRATCH = "name:scratch"
local WORKSPACE_ANIM = { leaf = "workspaces", enabled = true, speed = 4, bezier = "easeOutExpo", style = "slidefadevert 20%" }

local function on_scratch()
  local ws = hl.get_active_workspace()
  return ws ~= nil and ws.name == "scratch"
end

local function go(target)
  if on_scratch() then
    hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "easeOutExpo", style = "fade" })
    hl.dispatch(hl.dsp.focus({ workspace = target }))
    hl.animation(WORKSPACE_ANIM)
  else
    hl.dispatch(hl.dsp.focus({ workspace = target }))
  end
end

local function vertical_target(dir)
  local ws = hl.get_active_workspace()
  if dir < 0 and ws and ws.id == 1 then return SCRATCH end
  if dir > 0 and on_scratch() then return 1 end
  return dir > 0 and "r+1" or "r-1"
end

-- SUPER + SHIFT + wheel steps through the workspaces that have windows, plus
-- one empty workspace after the last one (to start something new). The
-- scratchpad is skipped, and it stops at the ends instead of wrapping around.
local function step_workspace(dir)
  local cur = hl.get_active_workspace()
  local cur_id = cur and cur.id and cur.id > 0 and not cur.special and cur.id or nil

  local list, seen, last = {}, {}, 0
  local function add(id) if not seen[id] then seen[id] = true; table.insert(list, id) end end
  for _, w in ipairs(hl.get_workspaces()) do
    if w.id and w.id > 0 and not w.special and w.windows > 0 then
      add(w.id)
      if w.id > last then last = w.id end
    end
  end
  add(last + 1)                       -- the always-there empty one
  if cur_id then add(cur_id) end      -- keep our place even on another empty one
  table.sort(list)

  local pos = nil
  for i, id in ipairs(list) do if id == cur_id then pos = i end end

  local target
  if pos == nil then
    -- on the scratchpad: down goes to the first workspace, up does nothing
    if dir > 0 then target = list[1] end
  else
    target = list[pos + dir]          -- nil past either end: stay put
  end
  if target then go(target) end
end

-- ─── Overview ──────────────────────────────────────────────────────────────
-- SUPER + Z zooms out to every workspace, stacked vertically, niri-style.
-- Provided by the hyprland-scroll-overview plugin (installed with hyprpm, see
-- the README). Everything here is skipped while the plugin isn't loaded, so
-- the config works the same with or without it.
--
-- It's loaded at login by "hyprpm reload" in the autostart. After a Hyprland
-- update it won't load until you run "hyprpm update".
local function overview_loaded()
  return hl.plugin ~= nil and hl.plugin.scrolloverview ~= nil
end

if overview_loaded() then
  hl.config({
    plugin = {
      scrolloverview = {
        scale         = 0.5,
        workspace_gap = 40,
        layout        = "vertical",   -- matches the vertical workspace switching
        wallpaper     = 2,            -- wallpaper behind the overview and each workspace
        blur          = true,         -- frosted, like the windows
        shadow        = { enabled = true, range = 30, color = "rgba(1d2021ee)" },
      },
    },
  })
end

-- The overview shows every workspace that exists, and Hyprland deletes empty
-- workspaces when you leave them. So keep one empty "spare" workspace alive
-- right after the last one with windows: it shows up at the bottom of the
-- overview, ready to drop a window into. Refreshed when the overview opens and
-- whenever a window changes workspace (e.g. dragged into the spare).
local spare_rules, spare_id = {}, nil
local function refresh_spare()
  local last = 0
  for _, w in ipairs(hl.get_workspaces()) do
    if w.id and w.id > 0 and not w.special and w.windows > 0 and w.id > last then last = w.id end
  end
  local want = last + 1
  if want == spare_id then return end
  if spare_id and spare_rules[spare_id] then spare_rules[spare_id]:set_enabled(false) end
  if spare_rules[want] then
    spare_rules[want]:set_enabled(true)
  else
    spare_rules[want] = hl.workspace_rule({ workspace = tostring(want), persistent = true })
  end
  spare_id = want
end

if overview_loaded() then
  hl.on("window.move_to_workspace", refresh_spare)
end

local function toggle_overview()
  if overview_loaded() then
    refresh_spare()
    hl.plugin.scrolloverview.overview("toggle all")
  else
    notify("Overview is not loaded", "After a Hyprland update, run: hyprpm update")
  end
end

-- Scratchpad: a normal workspace named "scratch", not an overlay, so nothing
-- shows (or gets dimmed) behind it. Always exists, so waybar always shows it.
hl.workspace_rule({ workspace = SCRATCH, persistent = true })

-- ─── Screen zoom ───────────────────────────────────────────────────────────
-- Hold SUPER + the thumb "back" button and turn the wheel to zoom the whole
-- screen around the pointer, macOS-style (up = in, down = out; zooming all the
-- way out snaps back to 1x). Provided by the hyprland-macos-zoom plugin
-- (hyprpm, see the README); without it the back button and wheel act as before.
local function zoom_loaded()
  return hl.plugin ~= nil and hl.plugin.macos_zoom ~= nil
end

-- How it works: the plugin watches the wheel itself, before Hyprland's
-- keybinds, and swallows the scroll so the window under the pointer doesn't
-- scroll too. That only understands keyboard modifiers, so it stays off and
-- SUPER + back switches it on for as long as the button is held.
-- (A plain SUPER + wheel bind can't do this: Hyprland ignores wheel binds for
-- 300 ms after each one fires, binds:scroll_event_delay, and lets those
-- scrolls through to the window.)
local function zoom_scroll(on)
  hl.config({ plugin = { macos_zoom = { raw_scroll = on } } })
end

if zoom_loaded() then
  hl.config({
    plugin = {
      macos_zoom = {
        raw_scroll  = false,   -- on only while the back button is held (below)
        modifier    = "SUPER",
        sensitivity = 0.02,    -- zoom change per wheel movement (one notch ≈ +0.3x)
      },
    },
  })
end

-- Load the binds, handing over the helpers above.
local helpers = {
  bind            = bind,
  mainMod         = mainMod,
  scripts         = scripts,
  is_scrolling    = is_scrolling,
  by_layout       = by_layout,
  notify          = notify,
  toggle_layout   = toggle_layout,
  SCRATCH         = SCRATCH,
  on_scratch      = on_scratch,
  go              = go,
  vertical_target = vertical_target,
  step_workspace  = step_workspace,
  toggle_overview = toggle_overview,
  zoom_loaded     = zoom_loaded,
  zoom_scroll     = zoom_scroll,
}

local ok, err = pcall(function() dofile(confdir .. BINDS)(helpers) end)
if not ok then
  hl.exec_cmd("notify-send -u critical 'Keybinds: " .. BINDS .. " failed, using binds-old.lua' '"
    .. tostring(err):gsub("'", "") .. "'")
  dofile(confdir .. "binds-old.lua")(helpers)
end


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
  -- Ignore maximize requests from all apps.
  name           = "suppress-maximize-events",
  match          = { class = ".*" },
  suppress_event = "maximize",
})

hl.window_rule({
  -- Never lock or dim while something is fullscreen (videos, games)
  name         = "idle-inhibit-fullscreen",
  match        = { class = ".*" },
  idle_inhibit = "fullscreen",
})

hl.window_rule({
  -- Fix some dragging issues with XWayland
  name     = "fix-xwayland-drags",
  match    = {
    class      = "^$",
    title      = "^$",
    xwayland   = true,
    float      = true,
    fullscreen = false,
    pin        = false,
  },
  no_focus = true,
})

hl.window_rule({
  name  = "move-hyprland-run",
  match = { class = "hyprland-run" },
  move  = "20 monitor_h-120",
  float = true,
})

-- Small utility windows float, centered
hl.window_rule({
  name   = "float-utilities",
  match  = { class = "^(org\\.pulseaudio\\.pavucontrol|\\.?blueman-manager.*|nwg-look|rice\\.floating)$" },
  float  = true,
  size   = "monitor_w*0.45 monitor_h*0.55",
  center = true,
})

-- File pickers float, centered
hl.window_rule({
  name   = "float-file-dialogs",
  match  = { title = "^(Open File|Open Files|Open Folder|Save File|Save As|Select a File|File Upload|Choose Files).*" },
  float  = true,
  size   = "monitor_w*0.6 monitor_h*0.65",
  center = true,
})

-- Ghostty draws its own translucent, blurred background (ghostty config:
-- background-opacity / background-blur), so its text stays fully crisp.
hl.window_rule({
  name    = "ghostty-own-glass",
  match   = { class = "^com\\.mitchellh\\.ghostty$" },
  opacity = "1.0 override 1.0 override",
})

-- Keep video, images and games fully solid
hl.window_rule({
  name    = "opaque-media",
  match   = { class = "^(mpv|imv|org\\.gnome\\.Loupe|vlc|steam_app_.*|Minecraft.*|freesmlauncher|obs|com\\.obsproject\\.Studio)$" },
  opacity = "1.0 override 1.0 override",
})

hl.window_rule({
  name    = "opaque-pip",
  match   = { title = "^(Picture[- ]in[- ][Pp]icture)$" },
  opacity = "1.0 override 1.0 override",
})

-- Browser picture-in-picture: small, pinned, bottom-right corner
hl.window_rule({
  name              = "pip",
  match             = { title = "^(Picture[- ]in[- ][Pp]icture)$" },
  float             = true,
  pin               = true,
  keep_aspect_ratio = true,
  size              = "monitor_w*0.25 monitor_h*0.25",
  move              = "monitor_w*0.75-12 monitor_h*0.75-12",
})


----------------------
---- LAYER RULES -----
----------------------

-- Frosted glass behind the translucent bar, launcher and notifications
hl.layer_rule({ name = "blur-waybar", match = { namespace = "^waybar$" },        blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ name = "blur-rofi",   match = { namespace = "^rofi$" },          blur = true, ignore_alpha = 0.3, animation = "popin 90%" })
hl.layer_rule({ name = "blur-mako",   match = { namespace = "^notifications$" }, blur = true, ignore_alpha = 0.3 })
