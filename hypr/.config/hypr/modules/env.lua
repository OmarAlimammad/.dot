-- env.lua — Environment variables.

-- Hyprland runs on the NVIDIA card (card0). The laptop screen is wired to the
-- Intel chip (card1), so that one has to stay in the list, second.
-- Back to Intel: comment these out and log in again.
hl.env("AQ_DRM_DEVICES", "/dev/dri/card0:/dev/dri/card1")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("LIBVA_DRIVER_NAME", "nvidia") -- video decoding; needs libva-nvidia-driver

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
