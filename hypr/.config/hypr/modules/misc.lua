-- misc.lua — Misc: wallpaper fallback, cursor, HDR, the lock screen.

hl.config({
  misc = {
    force_default_wallpaper = 0,      -- no anime mascot flash before awww loads
    disable_hyprland_logo   = true,
    background_color        = "rgb(282828)", -- bg0, like the bar and the terminal

    -- If the lock screen (quickshell) ever crashes, another one may take over
    -- the lock instead of the red "lockscreen died" screen being final.
    -- From a TTY: hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("hyprlock")'
    allow_session_lock_restore = true,
  },

  cursor = {
    hide_on_key_press = true,
    no_warps          = true,  -- the pointer stays put when the focus moves to another window
  },

  render = {
    -- Don't switch the monitor to HDR when a fullscreen app (e.g. browser) requests it.
    -- The laptop panel is SDR: auto-HDR causes a black flash (modeset) and a very dim image.
    cm_auto_hdr = 0,
  },
})
