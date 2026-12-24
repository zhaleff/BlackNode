--  d8b                         d8b        d8,      d8b
--  ?88                         ?88       `8P       88P
--   88b                         88b               d88
--   888  d88' d8888b?88   d8P   888888b   88b d888888    88bd88b  .d888b,
--   888bd8P' d8b_,dPd88   88    88P `?8b  88Pd8P' ?88    88P' ?8b ?8b,
--  d88888b   88b    ?8(  d88   d88,  d88 d88 88b  ,88b  d88   88P   `?8b
-- d88' `?88b,`?888P'`?88P'?8b d88'`?88P'd88' `?88P'`88bd88'   88b`?888P'
--                          )88
--                         ,d8P

local mainMod = "SUPER"
local rofi = "~/.config/rofi/scripts/"
local waybar = "~/.config/waybar/Scripts/launcher/"
local bin = "~/BlackNode/Configs/.local/bin/system/"
local qs = "qs -p ~/BlackNode/Configs/.config/quickshell/bn"
local audio = bin .. "audio/"
local display = bin .. "display/"
local step = 40

local function bind(keys, action, opts)
  hl.bind(mainMod .. " + " .. keys, action, opts)
end

local function exec(cmd)
  return hl.dsp.exec_cmd(cmd)
end

-- apps and scripts
local launchers = {
  { "B", "firefox" },
  { "D", "kitty" },
  { "E", "dolphin" },
  { "Y", "limusic-app" },
  { "R", "rofi -show drun" },
  { "SPACE", "bash " .. rofi .. "launcher.sh" },
  { "X", rofi .. "system/powermenu.sh" },
  { "G", qs .. " ipc call recorder toggle" },
  { "W", qs .. " ipc call wallpaper toggle" },
  { "V", qs .. " ipc call clipboard toggle" },
  { "SHIFT + P", qs .. " ipc call pomodoro toggle" },
  { "C", qs .. " ipc call calendar toggle" },
  { "SHIFT + N", "playerctl next" },
  { "SHIFT + B", "playerctl previous" },
  { "M", qs .. " ipc call music toggle" },
  { "ESCAPE", "hyprlock" },
  { "SHIFT + S", qs .. " ipc call screenshot region" },
  { "SHIFT + T", qs .. " ipc call tasks toggle" },
  { "SHIFT + X", "wlogout -b 6" },
  { "SHIFT + W", qs .. " ipc call whatsnew toggle" },
  { "SHIFT + Y", qs .. " ipc call syncthing toggle" },
  { "I", qs .. " ipc call wifi toggle" },
  { "O", qs .. " ipc call bluetooth toggle" },
  { "I", qs .. " ipc call wifi toggle" },
  { "SHIFT + A", qs .. " ipc call screenshot lens" },
  { "SHIFT + ESCAPE", "systemctl suspend" },
  { "CTRL + ALT + UP", waybar .. "launch.sh" },
  { "CTRL + ALT + DOWN", waybar .. "script.sh" },
}

for _, l in ipairs(launchers) do
  bind(l[1], exec(l[2]))
end

-- do not disturb (Quickshell)
bind("SHIFT + D", exec(qs .. " ipc call dnd toggle"))

-- notification history (Quickshell)
bind("N", exec(qs .. " ipc call notifications toggle"))

-- keyboard layout OSD (Quickshell)
bind("SHIFT + SPACE", exec(qs .. " ipc call layout toggle"))

-- window
bind("Q", hl.dsp.window.close())
bind("F", hl.dsp.window.float({ action = "toggle" }))
bind("SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
bind("P", hl.dsp.window.pseudo())

-- hjkl motion
local motion = {
  h = { name = "left", dx = -step, dy = 0 },
  j = { name = "down", dx = 0, dy = step },
  k = { name = "up", dx = 0, dy = -step },
  l = { name = "right", dx = step, dy = 0 },
}

for key, m in pairs(motion) do
  -- focus
  bind(key, hl.dsp.focus({ direction = m.name }))
  -- move tiled window
  bind("SHIFT + " .. key, hl.dsp.window.move({ direction = m.name }))
  -- resize floating
  bind("ALT + " .. key, hl.dsp.window.resize({ x = m.dx, y = m.dy, relative = true }), { repeating = true })
  -- move floating
  bind("CTRL + " .. key, hl.dsp.window.move({ x = m.dx, y = m.dy, relative = true }), { repeating = true })
end

-- columns (scrolling)
bind("CTRL + SHIFT + h", hl.dsp.layout("swapcol l"))
bind("CTRL + SHIFT + l", hl.dsp.layout("swapcol r"))
bind("period", hl.dsp.layout("move +col"))
bind("comma", hl.dsp.layout("move -col"))
bind("minus", hl.dsp.layout("colresize -0.1"))
bind("equal", hl.dsp.layout("colresize +0.1"))
bind("A", hl.dsp.layout("promote"))
bind("T", hl.dsp.layout("togglefit"))
bind("C", hl.dsp.layout("fit active"))
bind("SHIFT + C", hl.dsp.layout("fit visible"))
bind("Home", hl.dsp.layout("fit tobeg"))
bind("End", hl.dsp.layout("fit toend"))

-- workspaces
for i = 1, 9 do
  bind(i, hl.dsp.focus({ workspace = i }))
  bind("SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

bind("bracketright", hl.dsp.focus({ workspace = "e+1" }))
bind("bracketleft", hl.dsp.focus({ workspace = "e-1" }))
bind("SHIFT + bracketright", hl.dsp.window.move({ workspace = "e+1" }))
bind("SHIFT + bracketleft", hl.dsp.window.move({ workspace = "e-1" }))

-- workspace overview (Quickshell)
bind("TAB", exec(qs .. " ipc call workspaces toggle"))

-- scratchpad
bind("S", hl.dsp.workspace.toggle_special("magic"))
bind("ALT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- mouse
bind("mouse_down", hl.dsp.focus({ workspace = "e+1" }))
bind("mouse_up", hl.dsp.focus({ workspace = "e-1" }))
bind("SHIFT + mouse_down", hl.dsp.layout("move +col"))
bind("SHIFT + mouse_up", hl.dsp.layout("move -col"))
bind("mouse:272", hl.dsp.window.drag(), { mouse = true })
bind("mouse:273", hl.dsp.window.resize(), { mouse = true })

-- media keys
local media = {
  { "XF86AudioNext", "playerctl next" },
  { "XF86AudioPrev", "playerctl previous" },
  { "XF86AudioPlay", "playerctl play-pause" },
  { "XF86AudioPause", "playerctl play-pause" },
  { "XF86AudioMute", qs .. " ipc call audio mute" },
}

for _, m in ipairs(media) do
  hl.bind(m[1], exec(m[2]), { locked = true })
end

-- volume and brightness (held)
local held = {
  { "XF86AudioRaiseVolume", qs .. " ipc call audio increment" },
  { "XF86AudioLowerVolume", qs .. " ipc call audio decrement" },
  { "XF86MonBrightnessUp", qs .. " ipc call brightness increment" },
  { "XF86MonBrightnessDown", qs .. " ipc call brightness decrement" },
}

for _, h in ipairs(held) do
  hl.bind(h[1], exec(h[2]), { locked = true, repeating = true })
end
