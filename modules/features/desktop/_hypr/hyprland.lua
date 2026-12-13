-- Native modular Hyprland Lua configuration
local config_dir = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr"
package.path = config_dir .. "/?.lua;" .. package.path

require("general")
require("monitors")
require("keybinds")
require("rules")
require("execs")
