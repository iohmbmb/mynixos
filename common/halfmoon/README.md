# Halfmoon

A Quickshell desktop for NixOS and Hyprland. One folder for both computers.

## Try it first

`sh try.sh` opens the shell in a window, with a small Hyprland of its own. Nothing is installed, and its settings are deleted when you quit with Alt+M.

`sh try.sh here` runs it on your real desktop until Ctrl+C. Close your own bar first.

The buttons are real in both: volume, Wi-Fi, Bluetooth, Restart, Shut down and Rebuild act on your computer. In the window, the lock and Log out only affect the window.

## Install

1. Put this folder next to your NixOS configuration, for example `/etc/nixos/halfmoon`. If your configuration is a flake in git, run `git add halfmoon`, or Nix will not see it.
2. In `configuration.nix`:

   ```nix
   imports = [ ./halfmoon/halfmoon.nix ];
   halfmoon.user = "YOU";
   ```
3. Stop what this replaces: your bar, rofi, notification daemon (mako, dunst, swaync), wallpaper daemon (hyprpaper, swww) and hyprsunset. Two notification daemons cannot run together.
4. Add one line to your Hyprland configuration (see below), rebuild, then log out and in.

After an update of the folder, rebuild and restart the shell: `qs kill -c halfmoon; qs -d -c halfmoon`

## Settings

Copy `config.example.json` to `~/.config/halfmoon/config.json` and change what you want. Every key is optional and changes apply when you save. Each computer keeps its own file.

| Key | Meaning |
|---|---|
| `mainScreen` | Name from `hyprctl monitors`. Without it, the first screen is the main one |
| `workspacesPerScreen` | 3 by default. With one screen you get twice as many |
| `latitude`, `longitude` | For the weather. Paris by default |
| `wallpapers` | Folder of pictures |
| `ollamaUrl`, `model` | On the laptop, this can point to the desktop. An empty model means the first one installed. The one you pick in the assistant wins over this |
| `calendars` | `[{ "name": "Work", "url": "https://....ics" }]` |
| `hotEdge` | `false` stops the bottom edge from opening the launcher |
| `font`, `mono` | Figtree and IBM Plex Mono by default |
| `textScale` | Size of all text. 1.1 by default, 1 is smaller, 1.2 is bigger |

A private calendar address works like a password: anyone who has it can read the calendar. Keep it out of a public dotfiles repository.

## Hyprland

One line starts the shell and sets the keys.

- 0.55 and later, in `hyprland.lua`: `dofile("/etc/xdg/quickshell/halfmoon/hyprland.lua")`
- Older, in `hyprland.conf`: `source = /etc/xdg/quickshell/halfmoon/hyprland.conf`

| Keys | |
|---|---|
| Super + Space | Launcher |
| Super + A | Assistant |
| Super + N | Control centre |
| Super + Shift + V | Clipboard |
| Super + E | Files |
| Super + Shift + W | Wallpaper |
| Super + L | Lock |

Remove your own binds for the same keys, or both will run. To change a key, copy the lines you want into your own file instead of using the one-line version.

With two screens, tie the workspaces to them, with your own names from `hyprctl monitors`:

```lua
for i = 1, 3 do hl.workspace_rule({ workspace = tostring(i), monitor = "DP-1", default = i == 1 }) end
for i = 4, 6 do hl.workspace_rule({ workspace = tostring(i), monitor = "HDMI-A-1", default = i == 4 }) end
```

Any part of the shell can have a key: `qs ipc -c halfmoon call shell toggle weather`. Other panels for `shell toggle`: `workspaces`, `weather`, `system`, `sound`, `light`, `bluetooth`, `network`, `battery`, `center`. Also `shell clipboard`, `shell calendar`, `shell monitor`, `shell mixer`, `shell network` and `shell files`.

## The lock screen

**It is not secure until you have opened it once with your password.** Until then every lock is a practice lock that opens by itself after 30 seconds, and says so at the bottom left. This way a mistake cannot shut you out.

1. Save your work, then run `qs ipc -c halfmoon call shell practiceLock`.
2. Type your password and press Enter. If it opens before the 30 seconds, the lock is now real.
3. If it only opened by itself, keep your current locker and look at the messages in the terminal.

To lock when idle, use `qs ipc -c halfmoon call shell lock` as `lock_cmd` in hypridle.

If the shell ever crashes while locked, Hyprland keeps the screen locked on purpose. Press Ctrl+Alt+F3, log in, and run `loginctl terminate-user $USER`. That ends your session, so unsaved work is lost.

## The login screen

Try it first, in a window: `sh try.sh greeter ~/Videos/YourFolder`. Any word works as a password there, and `no` shows the error. Do not type your real one.

`halfmoon.nix` already includes it. To turn it on:

```nix
halfmoon.greeter = {
  enable = true;
  videos = "/home/YOU/Videos/YourFolder";
  keyboard = "fr";                       # the layout you type your password with
  settings.mainScreen = "DP-1";          # optional, same keys as config.json
};
```

1. Check `keyboard`. With the wrong layout, your password will not match.
2. Remove your current greeter's own settings (SDDM, GDM, ReGreet, tuigreet).
3. Use `sudo nixos-rebuild boot`, then restart. This leaves your running session alone.

If it does not start, a plain text login takes its place. If the screen stays black, press Ctrl+Alt+F2 for a console, or pick the previous generation in the boot menu. Its messages are in `/var/lib/halfmoon-greeter/log`.

- If you log in and land back on the login screen, the session itself stopped. `~/.cache/halfmoon-session.log` says why. The button at the bottom left, shown when there is more than one session, changes which one starts.
- The mouse cursor is the one from home-manager's `home.pointerCursor`. Without it, set `cursor = { package = pkgs.bibata-cursors; name = "Bibata-Modern-Classic"; size = 24; };` with your own theme.
- The greeter cannot read your home folder. Only the video folder is shown to it, read-only. The files in it must be readable by others (`chmod -R a+rX` on that folder), and other users of the computer could then see them.
- Videos can be mp4, m4v, webm, mkv or mov. They play without sound.
- If no video shows, a line at the bottom says why. The details are in the log: `/tmp/halfmoon-try.log` for the preview.
- Colours follow the video, like Match does with a wallpaper.

## Good to know

- Files never overwrites: a second `photo.png` becomes `photo (2).png`. Deleting goes to the Trash, and only the Trash can delete for good.
- Clipboard history is stored on disk by cliphist, including passwords you copy by hand; those a password manager marks as sensitive are skipped. `cliphist wipe` empties it.
- Recordings go to `~/Videos`, without sound.
- To forget everything the shell remembers, delete `settings.json` in `~/.local/state/quickshell`. This also puts the lock back in practice mode.
