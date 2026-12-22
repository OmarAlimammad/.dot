-- animations.lua — Animation curves and which animation each thing uses.
--
-- The same feel as quickshell (Theme.qml: ease, dur): in decelerating, about
-- 240 ms; out accelerating, about 160 ms; no bounce on anything big. Quickshell
-- animates its own windows (layerrules.lua). Speeds are in 100 ms.

-- Curves
hl.curve("standard",     { type = "bezier", points = { { 0.2, 0 },   { 0, 1 } } })       -- changes in place
hl.curve("decel",        { type = "bezier", points = { { 0.2, 0.8 }, { 0.2, 1 } } })     -- in (Theme.ease.decel)
hl.curve("accel",        { type = "bezier", points = { { 0.3, 0 },   { 0.8, 0.15 } } })  -- out
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })    -- fades

-- A spring settles naturally and stays smooth when interrupted (dragging,
-- resizing, retiling mid-animation). Critically damped: no bounce.
hl.curve("snappy", { type = "spring", mass = 1, stiffness = 300, damping = 30 })

-- Animations
hl.animation({ leaf = "global",           enabled = true, speed = 2.4, bezier = "decel" })

-- Windows: a spring to move / resize / retile, a small scale in and out
hl.animation({ leaf = "windows",          enabled = true, speed = 5,   spring = "snappy" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 2.6, bezier = "decel",        style = "popin 92%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 1.6, bezier = "accel",        style = "popin 94%" })

-- Fades
hl.animation({ leaf = "fade",             enabled = true, speed = 2,   bezier = "decel" })
hl.animation({ leaf = "fadeIn",           enabled = true, speed = 1.6, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",          enabled = true, speed = 1.4, bezier = "almostLinear" })

-- Borders: the colour on focus change
hl.animation({ leaf = "border",           enabled = true, speed = 1.8, bezier = "standard" })

-- Layers of other programs (wallpaper, pickers)
hl.animation({ leaf = "layersIn",         enabled = true, speed = 2.4, bezier = "decel",        style = "slide" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 1.6, bezier = "accel",        style = "fade" })
hl.animation({ leaf = "fadeLayersIn",     enabled = true, speed = 1.6, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut",    enabled = true, speed = 1.4, bezier = "almostLinear" })

-- Workspaces stack vertically (windows scroll horizontally, workspaces go up/down),
-- with a 20% fade-trail so it doesn't feel like a hard pan. As long as the
-- bar's workspace line takes to glide there, or a little more.
hl.animation({ leaf = "workspaces",       enabled = true, speed = 3,   bezier = "decel",        style = "slidefadevert 20%" })
-- (The scratchpad is a normal workspace above workspace 1, so it uses the
--  vertical workspace slide too. This only affects special workspaces.)
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.6, bezier = "decel",        style = "slidefadevert 20%" })

hl.animation({ leaf = "zoomFactor",       enabled = true, speed = 4.2, bezier = "decel" })
