-- Starts the shell and sets its keys. For Hyprland 0.55 and later, add to your hyprland.lua:
--   dofile("/etc/xdg/quickshell/halfmoon/hyprland.lua")
local function shell(what) return hl.dsp.exec_cmd("qs ipc -c halfmoon call " .. what) end

hl.on("hyprland.start", function() hl.exec_cmd("qs -c halfmoon") end)

hl.bind("SUPER + SPACE", shell("shell toggle launcher"))
hl.bind("SUPER + A", shell("shell assistant"))
hl.bind("SUPER + N", shell("shell toggle center"))
hl.bind("SUPER + SHIFT + V", shell("shell clipboard"))
hl.bind("SUPER + E", shell("shell files"))
hl.bind("SUPER + SHIFT + W", shell("shell toggle wallpaper"))
hl.bind("SUPER + L", shell("shell lock"))

local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", shell("audio up"), held)
hl.bind("XF86AudioLowerVolume", shell("audio down"), held)
hl.bind("XF86AudioMute", shell("audio mute"), { locked = true })
hl.bind("XF86AudioMicMute", shell("audio muteMic"), { locked = true })
hl.bind("XF86MonBrightnessUp", shell("light up"), held)
hl.bind("XF86MonBrightnessDown", shell("light down"), held)

hl.window_rule({ match = { title = "^Halfmoon (Calendar|Monitor|Mixer|Network|Files)$" }, float = true })
