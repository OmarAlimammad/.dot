-- monitors.lua — Monitors: the laptop panel, and any other screen mirroring it.

hl.monitor({
  output   = "eDP-1",
  mode     = "preferred",
  position = "auto",
  scale    = "1",
})

hl.monitor({
  output   = "HDMI-A-1",
  mode     = "preferred",
  position = "auto",
  scale    = "1",
  mirror   = "eDP-1",
})

-- Any other output (USB-C / DisplayPort, a dock) mirrors the laptop too,
-- instead of extending the desktop the way Hyprland would by default.
hl.monitor({
  output   = "",
  mode     = "preferred",
  position = "auto",
  scale    = "1",
  mirror   = "eDP-1",
})
