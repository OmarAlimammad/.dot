-- layerrules.lua — Layer rules: quickshell's bar, menus, panels and notifications.

-- Frosted glass behind everything quickshell draws (namespace quickshell, quickshell-*)
hl.layer_rule({ name = "blur-quickshell", match = { namespace = "^quickshell(-.+)?$" }, blur = true, ignore_alpha = 0.3 })
-- The lock screen preview and the screenshot overlay cover the screen: no
-- slide (the overlay is a still of the screen, it must not move)
hl.layer_rule({ name = "quickshell-cover", match = { namespace = "^quickshell-(lock|shot)$" }, no_anim = true })
-- The bar and its tooltip card animate themselves (Reveal.qml), so they can
-- turn around halfway: Hyprland keeps its hands off
hl.layer_rule({ name = "quickshell-self", match = { namespace = "^quickshell(-tip)?$" }, no_anim = true })
-- The menus (apps, clipboard, …) slide in from the top, behind the bar (the
-- bar is on the overlay layer, the menus on the top one: Menu.qml)
hl.layer_rule({ name = "quickshell-menu", match = { namespace = "^quickshell-menu$" }, animation = "slide top" })
