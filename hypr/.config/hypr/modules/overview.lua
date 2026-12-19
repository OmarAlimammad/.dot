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
  local want = math.min(last + 1, MAX_WS)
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

function toggle_overview()
  if overview_loaded() then
    refresh_spare()
    hl.plugin.scrolloverview.overview("toggle all")
  else
    notify("Overview is not loaded", "After a Hyprland update, run: hyprpm update")
  end
end
