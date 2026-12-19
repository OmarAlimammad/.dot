-- misc.lua — Misc: wallpaper fallback, cursor, HDR.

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
