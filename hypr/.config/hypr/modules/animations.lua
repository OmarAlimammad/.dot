-- animations.lua — Animation curves and which animation each thing uses.

-- Curves
-- Entrances decelerate (fast start, soft landing); exits accelerate (get out of the way).
hl.curve("linear",       { type = "bezier", points = { { 0, 0 },    { 1, 1 } } })
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeOutExpo",  { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("emphDecel",    { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("emphAccel",    { type = "bezier", points = { { 0.3, 0 },  { 0.8, 0.15 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })

-- Springs: physical motion that settles naturally and stays smooth when interrupted
-- (e.g. dragging/resizing, or retiling mid-animation).
hl.curve("snappy", { type = "spring", mass = 1, stiffness = 300, damping = 30 })   -- critically damped, no bounce
hl.curve("bouncy", { type = "spring", mass = 1, stiffness = 260, damping = 24 })   -- tiny overshoot for pop-in

-- Animations
hl.animation({ leaf = "global",           enabled = true, speed = 6,   bezier = "easeOutQuint" })

-- Windows: spring for move/resize/retile, springy pop on open, quick accelerating exit
hl.animation({ leaf = "windows",          enabled = true, speed = 5,   spring = "snappy" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 4.5, spring = "bouncy",       style = "popin 85%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 2,   bezier = "emphAccel",    style = "popin 90%" })

-- Fades
hl.animation({ leaf = "fadeIn",           enabled = true, speed = 2,   bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",          enabled = true, speed = 1.6, bezier = "almostLinear" })
hl.animation({ leaf = "fade",             enabled = true, speed = 3,   bezier = "easeOutQuint" })

-- Borders: gentle colour transition on focus change
hl.animation({ leaf = "border",           enabled = true, speed = 4,   bezier = "easeOutQuint" })

-- Layers (bar, launcher, notifications)
hl.animation({ leaf = "layersIn",         enabled = true, speed = 3.5, bezier = "emphDecel",    style = "slide" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 1.8, bezier = "emphAccel",    style = "fade" })
hl.animation({ leaf = "fadeLayersIn",     enabled = true, speed = 2,   bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut",    enabled = true, speed = 1.5, bezier = "almostLinear" })

-- Workspaces stack vertically (windows scroll horizontally, workspaces go up/down),
-- with a 20% fade-trail so it doesn't feel like a hard pan
hl.animation({ leaf = "workspaces",       enabled = true, speed = 4,   bezier = "easeOutExpo",  style = "slidefadevert 20%" })
-- (The scratchpad is a normal workspace above workspace 1, so it uses the
--  vertical workspace slide too. This only affects special workspaces.)
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3.5, bezier = "emphDecel",    style = "slidefadevert 20%" })

hl.animation({ leaf = "zoomFactor",       enabled = true, speed = 7,   bezier = "easeOutQuint" })
