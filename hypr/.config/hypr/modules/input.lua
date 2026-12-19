-- input.lua — Keyboard, mouse and touchpad, and the touchpad gestures.

hl.config({
  input = {
    kb_layout    = "us,az",
    kb_variant   = "",
    kb_model     = "",
    kb_options   = "ctrl:nocaps,grp:win_space_toggle", -- SUPER + Space switches us ↔ az
    kb_rules     = "",

    follow_mouse = 1,

    sensitivity  = 0, -- -1.0 - 1.0, 0 means no modification.

    touchpad     = {
      natural_scroll = true,
    },
  },
})

-- Touchpad, matching the layout's two axes:
--   3 fingers up/down     → switch workspace (they're stacked vertically)
--   3 fingers left/right  → move between windows on the tape
--                           (content follows your fingers, like natural scrolling)
hl.gesture({
  fingers   = 3,
  direction = "vertical",
  action    = "workspace",
})

hl.gesture({
  fingers   = 3,
  direction = "left",
  action    = function() hl.dispatch(hl.dsp.focus({ direction = "right" })) end,
})

hl.gesture({
  fingers   = 3,
  direction = "right",
  action    = function() hl.dispatch(hl.dsp.focus({ direction = "left" })) end,
})
