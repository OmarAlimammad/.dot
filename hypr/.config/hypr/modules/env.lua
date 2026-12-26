-- env.lua — Environment variables.

-- Hybrid Intel + NVIDIA laptop. Hyprland itself runs on Intel, which the screen
-- is wired to: drawing it on NVIDIA (AQ_DRM_DEVICES) was tried on 2026-12-26 and
-- window animations lagged. X11 apps use NVIDIA for OpenGL; video decoding is on
-- Intel, like the browser itself.
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("LIBVA_DRIVER_NAME", "iHD") -- needs intel-media-driver

hl.env("XCURSOR_THEME", "Simp1e-Gruvbox-Dark")
hl.env("HYPRCURSOR_THEME", "Simp1e-Gruvbox-Dark")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
-- Qt apps take their colours, icons and font from qt6ct (~/.config/qt6ct)
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto") -- native Wayland for Electron apps (Vesktop)
-- GTK4 apps opt out of compositor blur by default; this lets Hyprland's
-- frosted-glass blur show behind them too (needs a re-login to apply).
hl.env("GDK_WAYLAND_DISABLE", "ext_background_effect_manager_v1")
