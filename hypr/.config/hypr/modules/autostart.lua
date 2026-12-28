-- autostart.lua — Programs started once at login.

hl.on("hyprland.start", function()
  -- As a service, so it's started again if it crashes (directly if that fails)
  hl.exec_cmd("systemctl --user reset-failed hypridle; systemctl --user restart hypridle || hypridle")
  -- Quickshell: the bar, OSD, notifications, menus and the settings panel
  hl.exec_cmd("qs")
  hl.exec_cmd("awww-daemon")
  -- Wait until the wallpaper daemon answers instead of racing it.
  -- (The lock screen uses the same file: Lock.qml.)
  hl.exec_cmd("for i in $(seq 50); do awww query >/dev/null 2>&1 && break; sleep 0.1; done; awww img ~/.config/hypr/wallpaper.png --transition-type=none")
  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")
  -- What you copied stays after closing the app it came from
  hl.exec_cmd("wl-clip-persist --clipboard regular")
  -- Load the hyprpm plugins (overview, zoom), then reload the
  -- config: the plugin settings in overview.lua / zoom.lua are skipped while
  -- a plugin isn't loaded, and Hyprland has no "plugin loaded" event to wait
  -- for instead, so a second pass is the way to apply them.
  hl.exec_cmd("hyprpm reload && hyprctl reload")
end)
