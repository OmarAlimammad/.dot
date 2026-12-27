-- binds.lua — every keybind. Uses the helpers from helpers.lua.
--
-- How it's laid out:
--   SUPER + key          go somewhere, or do the common thing
--   SUPER + SHIFT + key  the same, but take the window along
--   H / L  columns · J / K  inside a column · U / I  workspace above / below
-- Apps and window actions sit under the left hand.

local exec = hl.dsp.exec_cmd

-- Quickshell's menus (Menus.qml): the key opens the menu, the same key again
-- closes it.
local function menu(name) return exec("qs ipc call menu toggle " .. name) end

-- Is there a tiled window right below (dir = 1) or above (dir = -1) the
-- focused one, in the same column? Positions are where windows are heading,
-- not where an animation has them right now.
local function has_neighbour(dir)
  local w = hl.get_active_window()
  if not w or w.floating or not w.workspace then return false end
  local left, right  = w.at.x, w.at.x + w.size.x
  local top, bottom  = w.at.y, w.at.y + w.size.y
  for _, o in ipairs(hl.get_windows()) do
    if o.address ~= w.address and o.mapped and not o.hidden and not o.floating
      and o.workspace and o.workspace.id == w.workspace.id
      and o.at.x < right and o.at.x + o.size.x > left then
      if dir > 0 and o.at.y >= bottom - 1 then return true end
      if dir < 0 and o.at.y + o.size.y <= top + 1 then return true end
    end
  end
  return false
end

-- The bar shows the columns (Cols.qml), but Hyprland says nothing when they are
-- swapped or stacked: tell it, with an event of our own.
local function tell_columns() hl.dispatch(hl.dsp.event("columns")) end
local function rearrange(action)
  return function()
    if type(action) == "function" then action() else hl.dispatch(action) end
    tell_columns()
  end
end

-- Move the window up or down inside its column. At the top or bottom it stays
-- put: leaving the column is SUPER + [ / ], changing workspace is U / I.
local function move_in_column(dir)
  if has_neighbour(dir) then
    hl.dispatch(hl.dsp.window.move({ direction = dir > 0 and "down" or "up" }))
    tell_columns()
  end
end

-- Focus the window below or above inside the column. At the top or bottom
-- nothing happens: SUPER + J / K never jumps to another column.
local function focus_in_column(dir)
  if has_neighbour(dir) then
    hl.dispatch(hl.dsp.focus({ direction = dir > 0 and "down" or "up" }))
  end
end

-- Workspace above (dir = -1) or below (dir = 1): scratch → 1 → … → 5, no wrapping.
local function go_vertical(dir)
  local target = vertical_target(dir)
  if target then go(target) end
end

local function move_vertical(dir)
  local target = vertical_target(dir)
  if target and hl.get_active_window() then
    hl.dispatch(hl.dsp.window.move({ workspace = target }))
  end
end

-- ─── SUPER: go somewhere / the common thing ────────────────────────────────
bind(mainMod .. " + A",      exec("ghostty"), "Terminal")
bind(mainMod .. " + D",      menu("apps"), "App launcher")
bind(mainMod .. " + E",      exec("ghostty -e yazi"), "File manager (yazi)")
bind(mainMod .. " + V",      menu("clipboard"), "Clipboard history (Ctrl + T: move to templates)")
bind(mainMod .. " + COMMA",  menu("templates"), "Templates: saved snippets (Del: delete)")
bind(mainMod .. " + PERIOD", menu("emoji"), "Emoji picker")
bind(mainMod .. " + SLASH",  menu("keybinds"), "Show this keybind list")
bind(mainMod .. " + ESCAPE", exec(scripts .. "lock.sh"), "Lock screen")
bind(mainMod .. " + N",      exec("qs ipc call notifs dismiss"), "Dismiss notification")
bind(mainMod .. " + S",      exec("qs ipc call settings toggle"), "Settings panel: Wi-Fi, Bluetooth, sound, toggles, lock / power off")
bind(mainMod .. " + M",      exec("qs ipc call notifs panel"), "Notification history")
bind(mainMod .. " + C",      exec("qs ipc call calendar toggle"), "Calendar: your events and reminders")
bind(mainMod .. " + T",      exec("qs ipc call timer toggle"), "Timer and stopwatch; while a timer rings: stop it")
bind(mainMod .. " + R",      exec("qs ipc call system toggle"), "System: processor, memory, temperature, busiest apps, updates")
bind(mainMod .. " + B",      exec("qs ipc call bar toggle"), "Show / hide the bar")

bind(mainMod .. " + Q", hl.dsp.window.close(), "Close window")
bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized" }), "Maximize (keeps the bar and gaps)")
bind(mainMod .. " + O", hl.dsp.window.float({ action = "toggle" }), "Toggle floating")
bind(mainMod .. " + P", hl.dsp.window.pin({ action = "toggle" }), "Pin a floating window to every workspace")
bind(mainMod .. " + X", hl.dsp.layout("center"), "Center the focused column")
bind(mainMod .. " + BRACKETLEFT",  rearrange(hl.dsp.layout("consume_or_expel prev")), "Stack into the column on the left / pop out")
bind(mainMod .. " + BRACKETRIGHT", rearrange(hl.dsp.layout("consume_or_expel next")), "Stack into the column on the right / pop out")
bind(mainMod .. " + MINUS", hl.dsp.layout("colresize -0.05"), "Column 5% narrower", { repeating = true })
bind(mainMod .. " + EQUAL", hl.dsp.layout("colresize +0.05"), "Column 5% wider",    { repeating = true })
bind(mainMod .. " + W",     hl.dsp.layout("colresize all 0.95"), "Every column on this workspace back to 95% wide")

bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }),  "Focus column left")
bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }), "Focus column right")
bind(mainMod .. " + J", function() focus_in_column(1) end,  "Focus down in the column")
bind(mainMod .. " + K", function() focus_in_column(-1) end, "Focus up in the column")
bind(mainMod .. " + U", function() go_vertical(-1) end, "Workspace above (the scratchpad is above 1)")
bind(mainMod .. " + I", function() go_vertical(1) end,  "Workspace below")

for i = 1, MAX_WS do
  bind(mainMod .. " + " .. i, function() go(i) end, "Workspace " .. i)
end
bind(mainMod .. " + TAB",   function() go("previous") end, "Previous workspace")
bind(mainMod .. " + GRAVE", function() go(on_scratch() and "previous" or SCRATCH) end, "Scratchpad (above workspace 1) and back")
bind(mainMod .. " + Z",     toggle_overview, "Overview of all workspaces", { submap_universal = true })

-- ─── SUPER + SHIFT: same keys, take the window along ───────────────────────
bind(mainMod .. " + SHIFT + N", exec("qs ipc call notifs restore"), "Show the newest notification again")
bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), "Fullscreen")

bind(mainMod .. " + SHIFT + H", rearrange(by_layout(hl.dsp.layout("swapcol l"), hl.dsp.window.move({ direction = "left" }))),  "Move column left")
bind(mainMod .. " + SHIFT + L", rearrange(by_layout(hl.dsp.layout("swapcol r"), hl.dsp.window.move({ direction = "right" }))), "Move column right")
bind(mainMod .. " + SHIFT + J", function() move_in_column(1) end,  "Move window down in the column")
bind(mainMod .. " + SHIFT + K", function() move_in_column(-1) end, "Move window up in the column")
bind(mainMod .. " + SHIFT + U", function() move_vertical(-1) end, "Move window to the workspace above (the scratchpad is above 1)")
bind(mainMod .. " + SHIFT + I", function() move_vertical(1) end,  "Move window to the workspace below")

for i = 1, MAX_WS do
  bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }), "Move window to workspace " .. i)
end
bind(mainMod .. " + SHIFT + GRAVE", hl.dsp.window.move({ workspace = SCRATCH, follow = false }), "Send window to the scratchpad")

-- ─── SUPER + CTRL: toggle a setting ────────────────────────────────────────
bind(mainMod .. " + CTRL + C", exec("qs ipc call caffeine toggle"), "Caffeine: never dim, lock or sleep")
bind(mainMod .. " + CTRL + N", exec(scripts .. "sunset.sh"), "Night light")

-- ─── Screenshots ───────────────────────────────────────────────────────────
-- quickshell (Shot.qml): the screen freezes, then drag a region, click a
-- window or click the desktop for the whole monitor. Drawing on it and
-- clipboard-only are on the preview card. SHIFT = record it instead.
bind("PRINT",         exec("qs ipc call shot take"),     "Screenshot: drag a region, click a window or the desktop")
bind("SHIFT + PRINT", exec("qs ipc call record toggle"), "Record the screen: pick what, the same keys stop it")

-- ─── Mouse and touchpad ────────────────────────────────────────────────────
bind(mainMod .. " + mouse_down",  function() step_workspace(1) end,  "Workspace below (scroll; 1 to 5, skips the scratchpad)")
bind(mainMod .. " + mouse_up",    function() step_workspace(-1) end, "Workspace above (scroll)")
bind(mainMod .. " + SHIFT + mouse_down", function() step_window(1) end,  "Move window to the workspace below and follow it (scroll)")
bind(mainMod .. " + SHIFT + mouse_up",   function() step_window(-1) end, "Move window to the workspace above and follow it (scroll)")
bind_button(mainMod .. " + mouse:275",   hl.dsp.focus({ direction = "left" }),  "Focus column left (thumb back button)")
bind_button(mainMod .. " + mouse:276",   hl.dsp.focus({ direction = "right" }), "Focus column right (thumb forward button)")
bind_button(mainMod .. " + SHIFT + mouse:275", rearrange(by_layout(hl.dsp.layout("swapcol l"), hl.dsp.window.move({ direction = "left" }))),  "Move column left (thumb back button)")
bind_button(mainMod .. " + SHIFT + mouse:276", rearrange(by_layout(hl.dsp.layout("swapcol r"), hl.dsp.window.move({ direction = "right" }))), "Move column right (thumb forward button)")
bind(mainMod .. " + mouse_right", hl.dsp.focus({ direction = "right" }), "Next window (sideways scroll)")
bind(mainMod .. " + mouse_left",  hl.dsp.focus({ direction = "left" }),  "Previous window (sideways scroll)")
bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), "Move a window (drag)", { mouse = true })
bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), "Resize a window (drag)", { mouse = true })

-- Screen zoom: the plugin catches SUPER + CTRL + wheel before these binds do
-- (zoom.lua). They're here so SUPER + / lists it.
if zoom_loaded() then
  bind(mainMod .. " + CTRL + mouse_up",   function() hl.plugin.macos_zoom.adjust("in") end,  "Zoom the screen in (scroll)")
  bind(mainMod .. " + CTRL + mouse_down", function() hl.plugin.macos_zoom.adjust("out") end, "Zoom the screen out (scroll)")
end

-- ─── Hardware keys (also work on the lock screen) ──────────────────────────
bind("XF86AudioRaiseVolume",  exec(scripts .. "osd.sh volume up"),       "Volume up",       { locked = true, repeating = true })
bind("XF86AudioLowerVolume",  exec(scripts .. "osd.sh volume down"),     "Volume down",     { locked = true, repeating = true })
bind("XF86AudioMute",         exec(scripts .. "osd.sh volume mute"),     "Mute",            { locked = true })
bind("XF86AudioMicMute",      exec(scripts .. "osd.sh mic mute"),        "Mute microphone", { locked = true })
bind("XF86MonBrightnessUp",   exec(scripts .. "osd.sh brightness up"),   "Brightness up",   { locked = true, repeating = true })
bind("XF86MonBrightnessDown", exec(scripts .. "osd.sh brightness down"), "Brightness down", { locked = true, repeating = true })

bind("XF86AudioNext",  exec("playerctl next"),       "Next track",     { locked = true })
bind("XF86AudioPause", exec("playerctl play-pause"), "Play/pause",     { locked = true })
bind("XF86AudioPlay",  exec("playerctl play-pause"), "Play/pause",     { locked = true })
bind("XF86AudioPrev",  exec("playerctl previous"),   "Previous track", { locked = true })
