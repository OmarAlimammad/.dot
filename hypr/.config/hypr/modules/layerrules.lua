-- layerrules.lua — Layer rules: quickshell's bar, menus, panels and notifications.

-- Frosted glass behind everything quickshell draws (namespace quickshell, quickshell-*)
hl.layer_rule({ name = "blur-quickshell", match = { namespace = "^quickshell(-.+)?$" }, blur = true, ignore_alpha = 0.3 })
-- The menus, the lock screen preview and the screenshot overlay cover the
-- screen: no slide (the overlay is a still of the screen, it must not move)
hl.layer_rule({ name = "quickshell-menu", match = { namespace = "^quickshell-(menu|lock|shot)$" }, no_anim = true })
