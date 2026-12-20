-- look.lua — Look and feel: gaps, borders, opacity, shadows, blur.

hl.config({
  general = {
    -- Small gaps turn scrolling columns into separate "cards" on a tape.
    gaps_in          = 4,
    gaps_out         = 8,

    border_size      = 2,

    col              = {
      -- gruvbox yellow, the accent the OSD and the panels use: the focused
      -- window stands out; the rest fade into bg1. (Before: gray 928374.)
      active_border   = "rgba(d79921ff)",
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

    -- Slightly see-through windows; the blur below keeps text readable.
    -- Fullscreen stays solid, and video/images/games are excluded by a rule.
    active_opacity     = 0.92,
    inactive_opacity   = 0.88,
    fullscreen_opacity = 1,

    -- Unfocused windows are darkened a little, so focus shows at a glance.
    dim_inactive     = true,
    dim_strength     = 0.08,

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
      passes   = 3,
      noise    = 0.02,
      vibrancy = 0.2,
    },
  },

  animations = {
    enabled = true,
  },
})
