-- binds.lua — every keybind, loaded by hyprland.lua (see its KEYBINDINGS section).
-- The previous set is in binds-old.lua.
--
-- How it's laid out:
--   SUPER + key          go somewhere, or do the common thing
--   SUPER + SHIFT + key  the same, but take the window along
--   SUPER + CTRL + key   move the view only (pan the tape, walk the workspace stack)
--   SUPER + S, then key  rarely used toggles; a hint lists the keys
-- The right hand stays on H J K L; apps and window actions sit under the left.
--
-- `r` holds the helpers hyprland.lua passes in.

return function(r)
  local bind, mainMod, scripts = r.bind, r.mainMod, r.scripts
  local by_layout, go, vertical_target = r.by_layout, r.go, r.vertical_target
  local exec = hl.dsp.exec_cmd

  -- ─── Up / down: windows in a column, then the workspace stack ──────────────
  -- J / K move inside the column; at its top or bottom they carry on to the
  -- workspace above or below (the scratchpad sits above 1), niri-style.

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

  local function focus_vertical(dir)
    if has_neighbour(dir) then
      hl.dispatch(hl.dsp.focus({ direction = dir > 0 and "down" or "up" }))
    else
      go(vertical_target(dir))
    end
  end

  local function move_vertical(dir)
    if has_neighbour(dir) then
      hl.dispatch(hl.dsp.window.move({ direction = dir > 0 and "down" or "up" }))
    elseif hl.get_active_window() then
      hl.dispatch(hl.dsp.window.move({ workspace = vertical_target(dir) }))
    end
  end

  -- ─── SUPER: go somewhere / the common thing ────────────────────────────────
  bind(mainMod .. " + RETURN", exec("ghostty"), "Terminal")
  bind(mainMod .. " + D",      exec("rofi -show drun -show-icons"), "App launcher")
  bind(mainMod .. " + E",      exec("ghostty -e yazi"), "File manager (yazi)")
  bind(mainMod .. " + V",      exec("cliphist list | rofi -dmenu -display-columns 2 -p clipboard | cliphist decode | wl-copy"), "Clipboard history")
  bind(mainMod .. " + PERIOD", exec("rofi -modi emoji -show emoji"), "Emoji picker")
  bind(mainMod .. " + SLASH",  exec(scripts .. "keybinds.sh"), "Show this keybind list")
  bind(mainMod .. " + ESCAPE", exec("pidof hyprlock || hyprlock"), "Lock screen")
  bind(mainMod .. " + N",      exec("makoctl dismiss"), "Dismiss notification")

  bind(mainMod .. " + Q", hl.dsp.window.close(), "Close window")
  bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized" }), "Maximize (keeps the bar and gaps)")
  bind(mainMod .. " + U", hl.dsp.window.float({ action = "toggle" }), "Toggle floating")
  bind(mainMod .. " + P", hl.dsp.window.pin({ action = "toggle" }), "Pin a floating window to every workspace")
  bind(mainMod .. " + C", hl.dsp.layout("center"), "Center the focused column")
  bind(mainMod .. " + BRACKETLEFT",  hl.dsp.layout("consume_or_expel prev"), "Stack into the column on the left / pop out")
  bind(mainMod .. " + BRACKETRIGHT", hl.dsp.layout("consume_or_expel next"), "Stack into the column on the right / pop out")
  bind(mainMod .. " + MINUS", hl.dsp.window.resize({ x = 0, y = -40, relative = true }), "Window shorter", { repeating = true })
  bind(mainMod .. " + EQUAL", hl.dsp.window.resize({ x = 0, y = 40, relative = true }),  "Window taller",  { repeating = true })

  bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }),  "Focus column left")
  bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }), "Focus column right")
  bind(mainMod .. " + J", function() focus_vertical(1) end,  "Focus down; at the bottom, the workspace below")
  bind(mainMod .. " + K", function() focus_vertical(-1) end, "Focus up; at the top, the workspace above")

  for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    bind(mainMod .. " + " .. key, function() go(i) end, "Workspace " .. i)
  end
  bind(mainMod .. " + TAB",   function() go("previous") end, "Previous workspace")
  bind(mainMod .. " + GRAVE", function() go(r.on_scratch() and "previous" or r.SCRATCH) end, "Scratchpad (above workspace 1) and back")
  bind(mainMod .. " + Z",     r.toggle_overview, "Overview of all workspaces", { submap_universal = true })

  -- ─── SUPER + SHIFT: same keys, take the window along ───────────────────────
  bind(mainMod .. " + SHIFT + N", exec("makoctl restore"), "Restore the last notification")
  bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), "Fullscreen")

  bind(mainMod .. " + SHIFT + H", by_layout(hl.dsp.layout("swapcol l"), hl.dsp.window.move({ direction = "left" })),  "Move column left")
  bind(mainMod .. " + SHIFT + L", by_layout(hl.dsp.layout("swapcol r"), hl.dsp.window.move({ direction = "right" })), "Move column right")
  bind(mainMod .. " + SHIFT + J", function() move_vertical(1) end,  "Move window down; at the bottom, to the workspace below")
  bind(mainMod .. " + SHIFT + K", function() move_vertical(-1) end, "Move window up; at the top, to the workspace above")

  for i = 1, 10 do
    local key = i % 10
    bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), "Move window to workspace " .. i)
  end
  bind(mainMod .. " + SHIFT + GRAVE", hl.dsp.window.move({ workspace = r.SCRATCH, follow = false }), "Send window to the scratchpad")

  -- ─── SUPER + CTRL: move the view, not the focus ────────────────────────────
  bind(mainMod .. " + CTRL + H", hl.dsp.layout("move -col"), "Pan the tape left",  { repeating = true })
  bind(mainMod .. " + CTRL + L", hl.dsp.layout("move +col"), "Pan the tape right", { repeating = true })
  bind(mainMod .. " + CTRL + J", function() go(vertical_target(1)) end,  "Workspace below")
  bind(mainMod .. " + CTRL + K", function() go(vertical_target(-1)) end, "Workspace above (the scratchpad is above 1)")

  -- ─── SUPER + S: system menu ────────────────────────────────────────────────
  -- Press SUPER + S, then one key. A hint at the bottom of the screen lists
  -- them; any other key (or Escape) closes the menu.
  local function hint(what) hl.dispatch(exec(scripts .. "submap-hint.sh " .. what)) end

  bind(mainMod .. " + S", function()
    hl.dispatch(hl.dsp.submap("system"))
    hint("show")
  end, "System menu (then N, C, G, D, P, T or R)")

  hl.define_submap("system", "reset", function()
    local function sys(key, action, desc)
      bind(key, function() hint("hide"); hl.dispatch(action) end, "SUPER + S, then " .. key .. ": " .. desc)
    end
    sys("N", exec(scripts .. "sunset.sh"),    "night light")
    sys("C", exec(scripts .. "caffeine.sh"),  "caffeine (no idle or lock)")
    sys("G", exec(scripts .. "grayscale.sh"), "grayscale")
    sys("D", exec(scripts .. "dnd.sh"),       "do not disturb")
    sys("P", exec(scripts .. "powermenu.sh"), "power menu")
    sys("T", r.toggle_layout,                 "layout: scrolling ↔ dwindle")
    sys("R", hl.dsp.reload_config(),          "reload Hyprland")
    -- Everything else just closes the menu.
    hl.bind("catchall", function() hint("hide") end)
  end)

  -- ─── Screenshots ───────────────────────────────────────────────────────────
  bind("PRINT",         exec("hyprshot -m region"), "Screenshot: region")
  bind("SHIFT + PRINT", exec("hyprshot -m window"), "Screenshot: window")
  bind("CTRL + PRINT",  exec("hyprshot -m output"), "Screenshot: whole screen")

  -- ─── Mouse and touchpad ────────────────────────────────────────────────────
  bind(mainMod .. " + mouse_down",  hl.dsp.focus({ direction = "right" }), "Next window (scroll)")
  bind(mainMod .. " + mouse_up",    hl.dsp.focus({ direction = "left" }),  "Previous window (scroll)")
  bind(mainMod .. " + mouse_right", hl.dsp.focus({ direction = "right" }), "Next window (sideways scroll)")
  bind(mainMod .. " + mouse_left",  hl.dsp.focus({ direction = "left" }),  "Previous window (sideways scroll)")
  bind(mainMod .. " + SHIFT + mouse_down", function() r.step_workspace(1) end,  "Workspace below (scroll; skips the scratchpad, ends on an empty one)")
  bind(mainMod .. " + SHIFT + mouse_up",   function() r.step_workspace(-1) end, "Workspace above (scroll)")
  hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
  hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

  -- Hold SUPER + the thumb back button and turn the wheel to zoom the screen
  -- (hyprland-macos-zoom plugin; nothing happens without it).
  if r.zoom_loaded() then
    bind(mainMod .. " + mouse:275", function() r.zoom_scroll(true) end, "Hold, then wheel: zoom the screen")
    -- Back button released (with or without SUPER still down): wheel is normal again.
    hl.bind("mouse:275", function() r.zoom_scroll(false) end, { release = true, ignore_mods = true, non_consuming = true })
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
end
