-- zoom.lua — Screen zoom (SUPER + CTRL + wheel), from the hyprland-macos-zoom plugin.

-- Hold SUPER + CTRL and turn the wheel to zoom the whole screen around the
-- pointer, macOS-style (up = in, down = out; zooming all the way out snaps back
-- to 1x). Provided by the hyprland-macos-zoom plugin (hyprpm, see the README).
function zoom_loaded()
  return hl.plugin ~= nil and hl.plugin.macos_zoom ~= nil
end

-- How it works: the plugin watches the wheel itself, before Hyprland's
-- keybinds, and swallows the scroll so the window under the pointer doesn't
-- scroll too. It only acts when exactly these modifiers are held, so plain
-- SUPER + wheel (workspaces) is untouched.
if zoom_loaded() then
  hl.config({
    plugin = {
      macos_zoom = {
        raw_scroll  = true,
        modifier    = "SUPER+CTRL",
        sensitivity = 0.02,    -- zoom change per wheel movement (one notch ≈ +0.3x)
      },
    },
  })
end
