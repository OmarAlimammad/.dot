-- windowrules.lua — Window rules.

hl.window_rule({
  -- Ignore maximize requests from all apps.
  name           = "suppress-maximize-events",
  match          = { class = ".*" },
  suppress_event = "maximize",
})

hl.window_rule({
  -- Never lock or dim while something is fullscreen (videos, games)
  name         = "idle-inhibit-fullscreen",
  match        = { class = ".*" },
  idle_inhibit = "fullscreen",
})

hl.window_rule({
  -- Fix some dragging issues with XWayland
  name     = "fix-xwayland-drags",
  match    = {
    class      = "^$",
    title      = "^$",
    xwayland   = true,
    float      = true,
    fullscreen = false,
    pin        = false,
  },
  no_focus = true,
})

hl.window_rule({
  name  = "move-hyprland-run",
  match = { class = "hyprland-run" },
  move  = "20 monitor_h-120",
  float = true,
})

-- Small utility windows float, centered
hl.window_rule({
  name   = "float-utilities",
  match  = { class = "^(org\\.pulseaudio\\.pavucontrol|\\.?blueman-manager.*|nwg-look|rice\\.floating)$" },
  float  = true,
  size   = "monitor_w*0.45 monitor_h*0.55",
  center = true,
})

-- File pickers float, centered
hl.window_rule({
  name   = "float-file-dialogs",
  match  = { title = "^(Open File|Open Files|Open Folder|Save File|Save As|Select a File|File Upload|Choose Files).*" },
  float  = true,
  size   = "monitor_w*0.6 monitor_h*0.65",
  center = true,
})

-- Ghostty draws its own translucent, blurred background (ghostty config:
-- background-opacity / background-blur), so its text stays fully crisp.
hl.window_rule({
  name    = "ghostty-own-glass",
  match   = { class = "^com\\.mitchellh\\.ghostty$" },
  opacity = "1.0 override 1.0 override",
})

-- Keep video, images and games fully solid
hl.window_rule({
  name    = "opaque-media",
  match   = { class = "^(mpv|imv|org\\.gnome\\.Loupe|vlc|steam_app_.*|Minecraft.*|freesmlauncher|obs|com\\.obsproject\\.Studio)$" },
  opacity = "1.0 override 1.0 override",
})

hl.window_rule({
  name    = "opaque-pip",
  match   = { title = "^(Picture[- ]in[- ][Pp]icture)$" },
  opacity = "1.0 override 1.0 override",
})

-- Browser picture-in-picture: small, pinned, bottom-right corner
hl.window_rule({
  name              = "pip",
  match             = { title = "^(Picture[- ]in[- ][Pp]icture)$" },
  float             = true,
  pin               = true,
  keep_aspect_ratio = true,
  size              = "monitor_w*0.25 monitor_h*0.25",
  move              = "monitor_w*0.75-12 monitor_h*0.75-12",
})
