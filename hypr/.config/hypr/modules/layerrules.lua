-- layerrules.lua — Layer rules: quickshell's bar, menus, panels and notifications.

-- Frosted glass behind everything quickshell draws (namespace quickshell, quickshell-*)
hl.layer_rule({ name = "blur-quickshell", match = { namespace = "^quickshell(-.+)?$" }, blur = true, ignore_alpha = 0.3 })
-- The menus cover the screen (clicking outside closes them) and animate the card themselves
hl.layer_rule({ name = "quickshell-menu", match = { namespace = "^quickshell-menu$" }, no_anim = true })
