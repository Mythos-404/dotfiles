local mod = "SUPER"
local terminal = "kitty -1"

local function k(combo)
  return mod .. " + " .. combo
end

local function run(cmd)
  return hl.dsp.exec_cmd(cmd)
end

local locked = { locked = true }
local locked_repeat = { locked = true, repeating = true }
local mouse = { mouse = true }

-- Application launchers & tools
hl.bind(k("Return"), run(terminal))
hl.bind(k("Space"), run("qs ipc call launcher toggle"))
hl.bind(k("SHIFT + E"), run("thunar"))
hl.bind(k("ALT + V"), run("qs ipc call launcher clipboard"))
hl.bind(k("ALT + W"), run("qs ipc call launcher wallpapers"))
hl.bind(k("ALT + L"), run("qs ipc call lock lock"))
hl.bind(k("ALT + S"), run("hyprshot -m region"))
hl.bind(k("SHIFT + S"), run("hyprshot -m region --freeze"))
hl.bind(k("ALT + P"), run("hyprshot -m output"))
hl.bind(k("SHIFT + W"), run("wallpaper-random"))
hl.bind(k("SHIFT + G"), run("qs ipc call gameMode toggle"))
hl.bind(k("SHIFT + C"), run([[sleep 0.5 && hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })']]))

-- Window actions
hl.bind(k("SHIFT + Q"), hl.dsp.window.close())
hl.bind(k("M"), hl.dsp.window.fullscreen({ mode = "maximized", action = "set" }))
hl.bind(k("F"), hl.dsp.window.fullscreen({ action = "unset" }))
hl.bind(k("V"), hl.dsp.window.float())

-- Focus / move / resize (HJKL)
local directions = {
  { key = "H", dir = "l", dx = -30, dy = 0 },
  { key = "L", dir = "r", dx = 30, dy = 0 },
  { key = "J", dir = "d", dx = 0, dy = 30 },
  { key = "K", dir = "u", dx = 0, dy = -30 },
}

for _, d in ipairs(directions) do
  hl.bind(k(d.key), hl.dsp.focus({ direction = d.dir }))
  hl.bind(k("CTRL + " .. d.key), hl.dsp.window.move({ direction = d.dir }))
  hl.bind(k("SHIFT + " .. d.key), hl.dsp.window.resize({ x = d.dx, y = d.dy, relative = true }))
end

-- Workspaces 1..10
for n = 1, 10 do
  local key_num = tostring(n == 10 and 0 or n)
  local ws = tostring(n)
  hl.bind(k(key_num), hl.dsp.focus({ workspace = ws }))
  hl.bind(k("SHIFT + " .. key_num), hl.dsp.window.move({ workspace = ws }))
  hl.bind(k("CTRL + " .. key_num), hl.dsp.window.move({ workspace = ws, follow = false }))
  hl.bind(k("ALT + " .. key_num), run("swap-workspace " .. ws))
end

hl.bind(k("SHIFT + bracketleft"), hl.dsp.window.move({ workspace = "-1" }))
hl.bind(k("SHIFT + bracketright"), hl.dsp.window.move({ workspace = "+1" }))
hl.bind(k("CTRL + bracketleft"), hl.dsp.window.move({ workspace = "-1", follow = false }))
hl.bind(k("CTRL + bracketright"), hl.dsp.window.move({ workspace = "+1", follow = false }))

-- Monitors & scroll
hl.bind(k("Tab"), hl.dsp.focus({ monitor = "+1" }))
hl.bind(k("SHIFT + Tab"), hl.dsp.focus({ monitor = "-1" }))
hl.bind(k("mouse_down"), hl.dsp.focus({ workspace = "e+1" }))
hl.bind(k("mouse_up"), hl.dsp.focus({ workspace = "e-1" }))

-- Scratchpads
hl.bind(k("W"), run("scratchpad-toggle term kitty-dropterm kitty -1 --class kitty-dropterm"))
hl.bind(k("E"), run("scratchpad-toggle yazi kitty-yazi kitty -1 --class kitty-yazi zsh -c yazi"))
hl.bind(k("ALT + B"), run("scratchpad-toggle btop kitty-btop kitty -1 --class kitty-btop btop"))

-- Multimedia keys
hl.bind("XF86AudioRaiseVolume", run("volume-ctl --inc"), locked_repeat)
hl.bind("XF86AudioLowerVolume", run("volume-ctl --dec"), locked_repeat)
hl.bind("XF86MonBrightnessUp", run("brightnessctl set +5%"), locked_repeat)
hl.bind("XF86MonBrightnessDown", run("brightnessctl set 5%-"), locked_repeat)
hl.bind("XF86AudioMute", run("volume-ctl --toggle"), locked)
hl.bind("XF86AudioMicMute", run("volume-ctl --toggle-mic"), locked)
hl.bind("XF86Search", run("volume-ctl --toggle-mic"), locked)

-- Mouse drag / resize
hl.bind(k("mouse:272"), hl.dsp.window.drag(), mouse)
hl.bind(k("mouse:273"), hl.dsp.window.resize(), mouse)
