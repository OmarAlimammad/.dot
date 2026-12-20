-- layerrules.lua — Layer rules: the bar, launcher and notifications.

-- Frosted glass behind the translucent bar, launcher and notifications
hl.layer_rule({ name = "blur-waybar", match = { namespace = "^waybar$" },        blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ name = "blur-quickshell", match = { namespace = "^quickshell(-.+)?$" }, blur = true, ignore_alpha = 0.3 })
-- The menus cover the screen (clicking outside closes them) and animate the card themselves
hl.layer_rule({ name = "quickshell-menu", match = { namespace = "^quickshell-menu$" }, no_anim = true })
hl.layer_rule({ name = "blur-rofi",   match = { namespace = "^rofi$" },          blur = true, ignore_alpha = 0.3, animation = "popin 90%" })
hl.layer_rule({ name = "blur-mako",   match = { namespace = "^notifications$" }, blur = true, ignore_alpha = 0.3 })
