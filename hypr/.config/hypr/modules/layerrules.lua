-- layerrules.lua — Layer rules: quickshell's bar, menus, panels and notifications.

-- Frosted glass behind everything quickshell draws (namespace quickshell, quickshell-*)
hl.layer_rule({ name = "blur-quickshell", match = { namespace = "^quickshell(-.+)?$" }, blur = true, ignore_alpha = 0.3 })
-- The menus and the lock screen preview cover the screen and animate themselves
hl.layer_rule({ name = "quickshell-menu", match = { namespace = "^quickshell-(menu|lock)$" }, no_anim = true })
