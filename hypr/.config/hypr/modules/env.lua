-- env.lua — Environment variables.

-- Hybrid Intel + NVIDIA laptop: leave the iGPU as the default and use
-- `prime-run <app>` for the dGPU. Forcing these globally kept Brave on the
-- NVIDIA card (battery drain), and LIBVA=nvidia needs nvidia-vaapi-driver,
-- which isn't installed, so it also broke hardware video decoding.
-- hl.env("LIBVA_DRIVER_NAME", "nvidia")
-- hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")

hl.env("XCURSOR_THEME", "Simp1e-Gruvbox-Dark")
hl.env("HYPRCURSOR_THEME", "Simp1e-Gruvbox-Dark")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("HYPRSHOT_DIR", os.getenv("HOME") .. "/Pictures/Screenshots")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto") -- native Wayland for Electron apps (Vesktop)
-- GTK4 apps opt out of compositor blur by default; this lets Hyprland's
-- frosted-glass blur show behind them too (needs a re-login to apply).
hl.env("GDK_WAYLAND_DISABLE", "ext_background_effect_manager_v1")
