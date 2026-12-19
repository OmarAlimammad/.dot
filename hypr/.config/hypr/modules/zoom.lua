-- zoom.lua — Screen zoom (SUPER + back button + wheel), from the hyprland-macos-zoom plugin.

-- Hold SUPER + the thumb "back" button and turn the wheel to zoom the whole
-- screen around the pointer, macOS-style (up = in, down = out; zooming all the
-- way out snaps back to 1x). Provided by the hyprland-macos-zoom plugin
-- (hyprpm, see the README); without it the back button and wheel act as before.
function zoom_loaded()
  return hl.plugin ~= nil and hl.plugin.macos_zoom ~= nil
end

-- How it works: the plugin watches the wheel itself, before Hyprland's
-- keybinds, and swallows the scroll so the window under the pointer doesn't
-- scroll too. That only understands keyboard modifiers, so it stays off and
-- SUPER + back switches it on for as long as the button is held.
-- (A plain SUPER + wheel bind can't do this: Hyprland ignores wheel binds for
-- 300 ms after each one fires, binds:scroll_event_delay, and lets those
-- scrolls through to the window.)
function zoom_scroll(on)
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
