-- Starts the shell and sets its keys. For Hyprland 0.55 and later, add to your hyprland.lua:
--   dofile("/etc/xdg/quickshell/halfmoon/hyprland.lua")
local function shell(what) return hl.dsp.exec_cmd("qs ipc -c halfmoon call " .. what) end

hl.on("hyprland.start", function() hl.exec_cmd("qs -c halfmoon") end)

hl.bind("SUPER + SPACE", shell("shell toggle launcher"), { description = "Launcher" })
hl.bind("SUPER + A", shell("shell assistant"), { description = "Assistant" })
hl.bind("SUPER + SHIFT + A", shell("shell quick"), { description = "Quick question" })
hl.bind("SUPER + N", shell("shell toggle center"), { description = "Control centre" })
hl.bind("SUPER + SHIFT + V", shell("shell clipboard"), { description = "Clipboard" })
hl.bind("SUPER + E", shell("shell files"), { description = "Files" })
hl.bind("SUPER + SHIFT + W", shell("shell toggle wallpaper"), { description = "Wallpaper" })
hl.bind("SUPER + L", shell("shell lock"), { description = "Lock the screen" })
hl.bind("SUPER + TAB", shell("shell overview"), { description = "All windows" })
hl.bind("SUPER + F1", shell("shell keys"), { description = "This list of shortcuts" })
hl.bind("SUPER + SHIFT + C", shell("shell commandCenter"), { description = "Command Center" })
hl.bind("SUPER + PERIOD", shell("shell emoji"), { description = "Emoji" })

local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", shell("audio up"), held)
hl.bind("XF86AudioLowerVolume", shell("audio down"), held)
hl.bind("XF86AudioMute", shell("audio mute"), { locked = true })
hl.bind("XF86AudioMicMute", shell("audio muteMic"), { locked = true })
hl.bind("XF86MonBrightnessUp", shell("light up"), held)
hl.bind("XF86MonBrightnessDown", shell("light down"), held)

hl.window_rule({ match = { title = "^Halfmoon (Calendar|Monitor|Mixer|Network|Files|Den|News|Command Center)$" }, float = true })
