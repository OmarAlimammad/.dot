-- layouts.lua — Layouts: scrolling (the default), with dwindle and master as fallbacks.

-- Scrolling: windows are columns on an endless horizontal tape.
-- A lone window fills the screen. Otherwise every column is 95% wide and the
-- focused one is kept centered, so a thin slice of each neighbour peeks in
-- on both sides (at the tape ends you see a slice of wallpaper instead).
hl.config({
  scrolling = {
    fullscreen_on_one_column = true,
    column_width             = 0.95,
    explicit_column_widths   = "0.95",                   -- one width, no cycling
    focus_fit_method         = 0,                        -- 0 = keep focused column centered, 1 = just fit it
    follow_focus             = 1,
    wrap_focus               = false,                    -- the tape has ends: no jumping around
    wrap_swapcol             = false,
  },

  -- dwindle stays configured so SUPER + T can switch back any time.
  dwindle = {
    preserve_split = true,
  },

  master = {
    new_status = "master",
  },
})
