-- layerrules.lua — Layer rules: quickshell's bar, menus, panels and notifications.

-- Frosted glass behind everything quickshell draws (namespace quickshell, quickshell-*)
hl.layer_rule({ name = "blur-quickshell", match = { namespace = "^quickshell(-.+)?$" }, blur = true, ignore_alpha = 0.3 })
-- Quickshell animates all of its windows itself (Reveal.qml, Theme.qml's
-- motion), so they can turn around halfway: Hyprland keeps its hands off
hl.layer_rule({ name = "quickshell-self", match = { namespace = "^quickshell(-.+)?$" }, no_anim = true })
-- The frame around what is being recorded (RecordFrame.qml): not animated either, and no blur
hl.layer_rule({ name = "record-frame", match = { namespace = "^qs-record-frame$" }, no_anim = true })
-- The overview (OverviewSurface.qml) covers everything: nothing to blur, and it zooms by itself
hl.layer_rule({ name = "overview", match = { namespace = "^qs-overview$" }, no_anim = true })
