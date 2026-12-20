-- layerrules.lua — Layer rules: the bar, launcher and notifications.

-- Frosted glass behind the translucent bar, launcher and notifications
hl.layer_rule({ name = "blur-waybar", match = { namespace = "^waybar$" },        blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ name = "blur-quickshell", match = { namespace = "^quickshell(-osd)?$" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ name = "blur-rofi",   match = { namespace = "^rofi$" },          blur = true, ignore_alpha = 0.3, animation = "popin 90%" })
hl.layer_rule({ name = "blur-mako",   match = { namespace = "^notifications$" }, blur = true, ignore_alpha = 0.3 })
