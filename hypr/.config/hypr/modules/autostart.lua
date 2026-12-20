-- autostart.lua — Programs started once at login.

hl.on("hyprland.start", function()
  hl.exec_cmd("hypridle")
  -- The bar, OSD and notifications. To go back to waybar + mako:
  -- scripts/bar.sh waybar (this session), or put "waybar" and "mako" here
  -- (every login). If quickshell isn't running, a notification starts mako
  -- by itself (D-Bus activation).
  hl.exec_cmd("qs")
  hl.exec_cmd("awww-daemon")
  -- Wait until the wallpaper daemon answers instead of racing it.
  hl.exec_cmd("for i in $(seq 50); do awww query >/dev/null 2>&1 && break; sleep 0.1; done; awww img ~/.dot/walpaper.jpg --transition-type=none")
  -- (the low-battery warning is quickshell's now; bar.sh waybar starts battery.sh)
  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")
  -- Load hyprpm plugins (the SUPER + Z overview), then reload the config so
  -- the plugin's settings and hooks below get applied.
  hl.exec_cmd("hyprpm reload && hyprctl reload")
end)
