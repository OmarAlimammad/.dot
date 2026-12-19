--  ┌───────────────────────────────────────────────────────────┐
--  │  hyprland.lua — scrolling layout · gruvbox                │
--  │                                                           │
--  │  Palette (gruvbox dark)                                   │
--  │    bg0_h #1d2021  bg0 #282828  bg1 #3c3836  bg2 #504945   │
--  │    fg    #ebdbb2  gray #928374                            │
--  │    aqua  #689d6a / #8ec07c   yellow #d79921 / #fabd2f     │
--  │    orange #d65d0e / #fe8019  red #cc241d / #fb4934        │
--  │                                                           │
--  │  SUPER + /  shows every keybind with a description.       │
--  └───────────────────────────────────────────────────────────┘
--
--  Everything lives in modules/, loaded in this order. To go back to the
--  previous keybinds, require "binds-old" instead of "binds".

package.path = os.getenv("HOME") .. "/.config/hypr/modules/?.lua;" .. package.path

scripts = "~/.config/hypr/scripts/"

require("monitors")
require("autostart")
require("env")
require("look")
require("animations")
require("layouts")
require("misc")
require("input")
require("helpers")
require("overview")
require("zoom")
require("binds")
require("windowrules")
require("layerrules")
