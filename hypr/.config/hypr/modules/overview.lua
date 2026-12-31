-- overview.lua — Overview (SUPER + Z): the shell's own (quickshell's Overview.qml), and
-- the hyprland-scroll-overview plugin (SUPER + SHIFT + Z) until it can go.

-- What the overview does when you choose a window (address), or an empty workspace: go
-- there at once, without sliding. It covers the screen meanwhile and zooms into the
-- window itself. `bring` = take the window along to that workspace.
-- Until it's gone the focus doesn't follow the mouse: the pointer is wherever it was, and
-- when the overview goes, the window under it would take the focus from the chosen one. (3, not 0: with 0
-- it still does if one floats and the other doesn't.)
local follow, leaving = nil, 0
function overview_go(target, address, bring)
  if leaving == 0 then follow = hl.get_config("input.follow_mouse") end
  leaving = leaving + 1
  hl.config({ animations = { enabled = false }, input = { follow_mouse = 3 } })
  local window = address and "address:" .. address
  if bring then hl.dispatch(hl.dsp.window.move({ workspace = target, window = window, follow = false })) end
  hl.dispatch(hl.dsp.focus({ workspace = target }))
  if window then hl.dispatch(hl.dsp.focus({ window = window })) end
  hl.timer(function() hl.config({ animations = { enabled = true } }) end, { timeout = 60, type = "oneshot" })
  hl.timer(function()
    leaving = leaving - 1
    if leaving == 0 then hl.config({ input = { follow_mouse = follow } }) end
  end, { timeout = 500, type = "oneshot" })
end

-- SUPER + Q. The overview has it while it's open, except for an instant after a window
-- closed (see `regrab` in OverviewSurface.qml): then it does nothing, so that it can't
-- close a window you didn't select.
function close_window()
  if #hl.get_layers({ namespace = "qs-overview" }) == 0 then hl.dispatch(hl.dsp.window.close()) end
end

-- The plugin: SUPER + SHIFT + Z zooms out to every workspace, stacked vertically, niri-style.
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

-- The overview shows every workspace that exists; 1 … MAX_WS are persistent
-- (helpers.lua), so all of them are always there, empty or not.
function toggle_overview()
  if overview_loaded() then
    hl.plugin.scrolloverview.overview("toggle all")
  else
    notify("Overview is not loaded", "After a Hyprland update, run: hyprpm update")
  end
end
