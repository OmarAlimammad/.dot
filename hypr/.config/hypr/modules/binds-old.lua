-- binds-old.lua — the keybinds as they were before the Dec 2026 rewrite.
-- Not loaded unless hyprland.lua points BINDS at this file.
-- `r` holds the helpers hyprland.lua passes in (see the end of its KEYBINDINGS section).

return function(r)
  local bind, mainMod, scripts = r.bind, r.mainMod, r.scripts
  local by_layout, go, vertical_target = r.by_layout, r.go, r.vertical_target

  -- Apps
  bind(mainMod .. " + A",      hl.dsp.exec_cmd("ghostty"), "Terminal")
  bind(mainMod .. " + E",      hl.dsp.exec_cmd("ghostty -e yazi"), "File manager (yazi)")
  bind(mainMod .. " + D",      hl.dsp.exec_cmd("rofi -show drun -show-icons"), "App launcher")
  bind(mainMod .. " + PERIOD", hl.dsp.exec_cmd("rofi -modi emoji -show emoji"), "Emoji picker")
  bind(mainMod .. " + V",      hl.dsp.exec_cmd("cliphist list | rofi -dmenu -display-columns 2 -p clipboard | cliphist decode | wl-copy"), "Clipboard history")
  bind(mainMod .. " + SLASH",  hl.dsp.exec_cmd(scripts .. "keybinds.sh"), "Show this keybind list")

  -- Session
  bind(mainMod .. " + M",      hl.dsp.exec_cmd(scripts .. "powermenu.sh"), "Power menu")

  -- Toggles
  bind(mainMod .. " + ESCAPE", hl.dsp.exec_cmd("pidof hyprlock || hyprlock"), "Lock screen")
  bind(mainMod .. " + Y",      hl.dsp.exec_cmd(scripts .. "sunset.sh"), "Toggle night light")
  bind(mainMod .. " + C",      hl.dsp.exec_cmd(scripts .. "caffeine.sh"), "Toggle caffeine (no idle/lock)")
  bind(mainMod .. " + G",      hl.dsp.exec_cmd(scripts .. "grayscale.sh"), "Toggle grayscale")
  bind(mainMod .. " + N",      hl.dsp.exec_cmd("makoctl dismiss"), "Dismiss notification")
  bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("makoctl restore"), "Restore last notification")
  bind(mainMod .. " + B",         hl.dsp.exec_cmd(scripts .. "dnd.sh"), "Toggle do-not-disturb (B for bell)")

  -- Screenshots
  bind("PRINT",          hl.dsp.exec_cmd("hyprshot -m region"), "Screenshot: region")
  bind("SHIFT + PRINT",  hl.dsp.exec_cmd("hyprshot -m window"), "Screenshot: window")
  bind("CTRL + PRINT",   hl.dsp.exec_cmd("hyprshot -m output"), "Screenshot: whole screen")

  -- Window state
  bind(mainMod .. " + Q",         hl.dsp.window.close(), "Close window")
  bind(mainMod .. " + U",         hl.dsp.window.float({ action = "toggle" }), "Toggle floating")
  bind(mainMod .. " + P",         hl.dsp.window.pseudo(), "Toggle pseudotile")
  bind(mainMod .. " + SHIFT + P", hl.dsp.window.pin({ action = "toggle" }), "Pin floating window on all workspaces")
  bind(mainMod .. " + F",         hl.dsp.window.fullscreen({ mode = "fullscreen" }), "Fullscreen")
  bind(mainMod .. " + CTRL + F",  hl.dsp.window.fullscreen({ mode = "maximized" }), "Maximize (keep bar and gaps)")

  -- Focus
  bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }),  "Focus left")
  bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }), "Focus right")
  bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }),    "Focus up")
  bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }),  "Focus down")

  -- Move
  bind(mainMod .. " + SHIFT + H", by_layout(hl.dsp.layout("swapcol l"), hl.dsp.window.move({ direction = "left" })),  "Move column/window left")
  bind(mainMod .. " + SHIFT + L", by_layout(hl.dsp.layout("swapcol r"), hl.dsp.window.move({ direction = "right" })), "Move column/window right")
  bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }),   "Move window up")
  bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }), "Move window down")

  -- Scrolling layout
  bind(mainMod .. " + BRACKETLEFT",  hl.dsp.layout("consume_or_expel prev"), "Stack into column on the left / pop out")
  bind(mainMod .. " + BRACKETRIGHT", hl.dsp.layout("consume_or_expel next"), "Stack into column on the right / pop out")
  bind(mainMod .. " + W",            hl.dsp.layout("colresize all 0.95"), "Reset every column here to the default 95% width")
  bind(mainMod .. " + X",            hl.dsp.layout("center"), "Center focused column")
  bind(mainMod .. " + CTRL + H",     hl.dsp.layout("move -col"), "Scroll the tape left", { repeating = true })
  bind(mainMod .. " + CTRL + L",     hl.dsp.layout("move +col"), "Scroll the tape right", { repeating = true })
  bind(mainMod .. " + MINUS", by_layout(hl.dsp.layout("colresize -0.05"), hl.dsp.window.resize({ x = -40, y = 0, relative = true })), "Narrower", { repeating = true })
  bind(mainMod .. " + EQUAL", by_layout(hl.dsp.layout("colresize +0.05"), hl.dsp.window.resize({ x = 40, y = 0, relative = true })),  "Wider", { repeating = true })
  bind(mainMod .. " + SHIFT + MINUS", hl.dsp.window.resize({ x = 0, y = -40, relative = true }), "Shorter", { repeating = true })
  bind(mainMod .. " + SHIFT + EQUAL", hl.dsp.window.resize({ x = 0, y = 40, relative = true }),  "Taller", { repeating = true })

  -- Dwindle
  bind(mainMod .. " + O", hl.dsp.layout("togglesplit"), "Toggle split direction (dwindle)")

  bind(mainMod .. " + T", r.toggle_layout, "Toggle layout: scrolling ↔ dwindle")

  -- Workspaces
  for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    bind(mainMod .. " + " .. key, function() go(i) end, "Workspace " .. i)
    bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), "Move window to workspace " .. i)
  end
  bind(mainMod .. " + TAB", function() go("previous") end, "Previous workspace")

  bind(mainMod .. " + CTRL + J", function() go(vertical_target(1)) end,  "Workspace below")
  bind(mainMod .. " + CTRL + K", function() go(vertical_target(-1)) end, "Workspace above (scratchpad is above 1)")
  bind(mainMod .. " + CTRL + SHIFT + J", function() hl.dispatch(hl.dsp.window.move({ workspace = vertical_target(1) })) end,  "Move window to workspace below")
  bind(mainMod .. " + CTRL + SHIFT + K", function() hl.dispatch(hl.dsp.window.move({ workspace = vertical_target(-1) })) end, "Move window to workspace above")

  bind(mainMod .. " + Z", r.toggle_overview, "Overview of all workspaces", { submap_universal = true })

  bind(mainMod .. " + GRAVE", function() go(r.on_scratch() and "previous" or r.SCRATCH) end, "Toggle scratchpad (workspace above 1)")
  bind(mainMod .. " + SHIFT + GRAVE", hl.dsp.window.move({ workspace = r.SCRATCH, follow = false }), "Send window to scratchpad")

  -- Screen zoom
  if r.zoom_loaded() then
    bind(mainMod .. " + mouse:275", function() r.zoom_scroll(true) end, "Hold, then wheel: zoom the screen")
    hl.bind("mouse:275", function() r.zoom_scroll(false) end, { release = true, ignore_mods = true, non_consuming = true })
  end

  -- Mouse / touchpad scroll
  bind(mainMod .. " + mouse_down",  hl.dsp.focus({ direction = "right" }), "Next window (scroll)")
  bind(mainMod .. " + mouse_up",    hl.dsp.focus({ direction = "left" }),  "Previous window (scroll)")
  bind(mainMod .. " + mouse_right", hl.dsp.focus({ direction = "right" }), "Next window (sideways scroll)")
  bind(mainMod .. " + mouse_left",  hl.dsp.focus({ direction = "left" }),  "Previous window (sideways scroll)")
  bind(mainMod .. " + SHIFT + mouse_down", function() r.step_workspace(1) end,  "Workspace below (scroll; skips scratchpad, ends on an empty one)")
  bind(mainMod .. " + SHIFT + mouse_up",   function() r.step_workspace(-1) end, "Workspace above (scroll)")
  hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
  hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

  -- Volume and brightness keys, with an on-screen bar through mako
  bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(scripts .. "osd.sh volume up"),     "Volume up",       { locked = true, repeating = true })
  bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(scripts .. "osd.sh volume down"),   "Volume down",     { locked = true, repeating = true })
  bind("XF86AudioMute",         hl.dsp.exec_cmd(scripts .. "osd.sh volume mute"),   "Mute",            { locked = true })
  bind("XF86AudioMicMute",      hl.dsp.exec_cmd(scripts .. "osd.sh mic mute"),      "Mute microphone", { locked = true })
  bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(scripts .. "osd.sh brightness up"),   "Brightness up",   { locked = true, repeating = true })
  bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(scripts .. "osd.sh brightness down"), "Brightness down", { locked = true, repeating = true })

  -- Media keys (playerctl)
  bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       "Next track",     { locked = true })
  bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), "Play/pause",     { locked = true })
  bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), "Play/pause",     { locked = true })
  bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   "Previous track", { locked = true })
end
