-- overview.lua — Overview (SUPER + Z), from the hyprland-scroll-overview plugin.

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

-- The overview shows every workspace that exists; 1 … MAX_WS are persistent
-- (helpers.lua), so all of them are always there, empty or not.
function toggle_overview()
  if overview_loaded() then
    hl.plugin.scrolloverview.overview("toggle all")
  else
    notify("Overview is not loaded", "After a Hyprland update, run: hyprpm update")
  end
end
