-- look.lua — Look and feel: gaps, borders, opacity, shadows, blur.

hl.config({
  general = {
    -- Small gaps turn scrolling columns into separate "cards" on a tape.
    gaps_in          = 4,
    gaps_out         = 8,

    border_size      = 2,

    col              = {
      -- gruvbox gray: focused window is a light gray frame, the rest fade into bg1
      -- (yellow d79921 was tried on 2026-12-20 and rejected)
      active_border   = "rgba(928374ff)",
      inactive_border = "rgba(3c3836ff)",
    },

    resize_on_border = true,
    allow_tearing    = false,

    layout           = "scrolling",

    snap             = {
      enabled = true, -- floating windows snap to edges and each other
    },
  },

  decoration = {
    rounding         = 0,

    -- The focused window is solid, so what you read is never blurred
    -- wallpaper; the others are a touch see-through. Ghostty draws its own
    -- glass (ghostty config), video/images/games stay solid (windowrules.lua).
    active_opacity     = 1,
    inactive_opacity   = 0.94,
    fullscreen_opacity = 1,

    -- Unfocused windows are darkened a little, so focus shows at a glance.
    dim_inactive     = true,
    dim_strength     = 0.04,

    shadow           = {
      enabled        = true,
      range          = 12,
      render_power   = 3,
      color          = "rgba(1d2021ee)",
      color_inactive = "rgba(1d202166)",
    },

    -- Frosted glass: the wallpaper behind windows, the bar, the menus and
    -- notifications is blurred into soft colour instead of showing through sharp.
    blur             = {
      enabled  = true,
      size     = 10,
      passes   = 2,       -- 3 costs the iGPU a lot more for barely any difference
      noise    = 0.02,
      vibrancy = 0.2,
    },
  },

  animations = {
    enabled = true,
  },
})
