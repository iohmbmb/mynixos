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

After an update of the folder, rebuild and restart the shell: `qs kill -c halfmoon; qs -d -c halfmoon`. New keys only work once Hyprland reads its settings again: `hyprctl reload`

## Settings

Each setting is where it is used. The **Settings** page of the Command Center holds the look, the terminal and the rebuild command. The town is in the weather panel, the clock style, countries and reminders are in the calendar, workspaces per screen is on the Screens page, and what concerns the assistant is in its panel: click the model's name, then "More settings". What you change in these places wins over the file below, and "Undo" beside it goes back to the file. It is kept on this computer, in `~/.local/state/quickshell`.

To set things in a file instead, copy `config.example.json` to `~/.config/halfmoon/config.json` and change what you want. Every key is optional and changes apply when you save. Each computer keeps its own file.

| Key | Meaning |
|---|---|
| `mainScreen` | Name from `hyprctl monitors`. Without it, the first screen is the main one |
| `workspacesPerScreen` | 3 by default. With one screen you get twice as many. Which ones a screen has comes from Hyprland: where they are now, then your workspace rules, then free numbers |
| `latitude`, `longitude` | For the weather. Paris by default |
| `wallpapers` | Folder of pictures |
| `ollamaUrl`, `model` | On the laptop, this can point to the desktop. An empty model means the first one installed. The one you pick in the assistant wins over this |
| `ollamaFar` | Another computer of yours with Ollama, such as `http://192.168.1.20:11434`. It is used whenever it answers, and `ollamaUrl` otherwise |
| `languages` | Translate goes to the first, or from the first to the second. `["English", "French"]` by default |
| `context` | How much of a chat the model keeps in mind, 8192 by default. More uses more video memory |
| `calendars` | `[{ "name": "Work", "url": "https://....ics" }]`. Easier: "Connect a calendar" in the Calendar window |
| `hotEdge` | `false` stops the bottom edge from opening the launcher |
| `searchUrl` | Where the assistant searches. `http://127.0.0.1:8899` by default, the SearXNG that `halfmoon.nix` starts |
| `holidays` | Countries whose public holidays you see, such as `"FR, ES"`. `FR-ALSACE` works too, empty for none. Easier: the arrow on Holidays in the calendar |
| `remindBefore` | Minutes before an event you are told, `0` for never |
| `lockAfter`, `screenOffAfter`, `sleepAfter` | Minutes without touching anything: 10, 12 and 20. `0` for never. Sleep is for battery only here. What you choose on the Sleep page wins over these |
| `passwordPrompts` | `false` keeps another program for admin passwords |
| `sharedFolder` | Where your events are kept, `~/.local/share/halfmoon/shared` by default |
| `privateApps` | What you copy while one of these apps is in front is never saved. `["keepassxc", "bitwarden", "1password"]` by default |
| `font`, `mono` | Figtree and IBM Plex Mono by default |
| `flake` | Folder of your NixOS configuration, for the System page. Found by itself in `~/.config/nixos`, `~/nixos`, `~/dotfiles` or `/etc/nixos` |
| `rebuild` | The command that rebuilds. By default one that fits the folder above. If you use an alias, put here what it stands for |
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
| Super + Shift + C | Command Center |

Remove your own binds for the same keys, or both will run. To change a key, copy the lines you want into your own file instead of using the one-line version.

With two screens you can tie the workspaces to them, with your own names from `hyprctl monitors`:

```lua
for i = 1, 3 do hl.workspace_rule({ workspace = tostring(i), monitor = "DP-1", default = i == 1 }) end
for i = 4, 6 do hl.workspace_rule({ workspace = tostring(i), monitor = "HDMI-A-1", default = i == 4 }) end
```

Any part of the shell can have a key: `qs ipc -c halfmoon call shell toggle weather`. Other panels for `shell toggle`: `workspaces`, `weather`, `system`, `sound`, `light`, `bluetooth`, `network`, `battery`, `center`. Also `shell clipboard`, `shell calendar`, `shell monitor`, `shell mixer`, `shell network` `shell files`, `shell shortcuts`, `shell gestures` and `shell keyboard`.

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
- The eye beside your password shows it until you log in or clear it. The keyboard button at the bottom right opens a keyboard on the screen. Touching the password line opens it too, and so does tablet mode.
- Colours follow the video, like Match does with a wallpaper.

## One calendar on two computers

Each computer writes its own file and reads both, so they never overwrite each other. Syncthing carries the folder directly between them, encrypted, without an account.

- **You already use Syncthing:** nothing to add. The shell finds the one that runs under your name. Do not set `halfmoon.sync`, it would start a second one.
- **You do not:** set `halfmoon.sync.enable = true;` on both and rebuild.

Then on both computers, open Calendar, Connect a calendar, and choose the other computer under **Your computers**. If it is not listed, paste its code. This only adds the calendar folder. If your NixOS file replaces what is added by hand (`overrideFolders`), the shell adds it again.

Changes travel when both are on. Nextcloud or another tool works too: point `sharedFolder` at a folder it already syncs. French school holidays are under Connect a calendar, School.

Click an event to change its hours, repeats, tag and notes, or type it in one go: `18:00-19:30 Gym every Tuesday`. The week view shows the hours: drag to make, move or lengthen an event.

Your tags travel too. The + makes one, its arrow renames, recolours or deletes it. Public holidays of France, Alsace, Belgium, Luxembourg and Germany are worked out on your computer. Those of other countries come from [Nager.Date](https://nagerholidays.com), which only learns the country, and are kept for half a year. Days off in a single region of those are left out.

## When you are away

The screen locks after 10 minutes, and before the computer sleeps, also when you close the lid. Videos, calls, recording and "Stay awake" hold the timer back. The times, sleeping when plugged in and the closed lid are on the **Sleep** page of the Command Center (also in the battery panel). Until your password has opened the lock once, it lets go by itself after 30 seconds. If you use hypridle, remove it.

## Shortcuts

The **Shortcuts** page of the Command Center lists every key Hyprland knows, and holds the touch gestures. Super+Tab shows all windows, Super+F1 searches the shortcuts in the launcher, Super+. finds an emoji. `timer 10 pizza` in the launcher sets a timer.

## Touch and tablet mode

For a laptop that folds, such as the Framework Laptop 12. Only in that computer's configuration:

```nix
halfmoon.touch.enable = true;
# Only for the Framework 12 with Intel Core Series 3:
# halfmoon.touch.module = "pinctrl_intel_platform";
```

Then rebuild and restart the computer. Open Shortcuts in the Command Center, then Touch, to choose what each one does, to practise them, or to use them in laptop mode too.

- From the edge with one finger: up for the keyboard (again to hide it), down for the calendar, in from the left for the assistant, in from the right for the control centre.
- With two fingers, long and quick: down closes what is on top, a panel first and the app otherwise. A slow one still scrolls.
- With three fingers: left and right change workspace, up opens the launcher, down closes panels. Four fingers up shows all windows, the others are free for you.
- A small helper, `scripts/touch.c`, reads the touchscreen and the tablet switch. It has no access to your keyboards. It does not hold touches back, so the app under your fingers sees them too.
- The picture turns with the tablet. Turn that off under Shortcuts, Touch.
- The keyboard is wvkbd. The lock and login screens have their own.
- To check the switch: `sudo libinput debug-events`, fold the screen, and look for `SWITCH_TOGGLE`.

## Kitty in the same colours

Halfmoon writes its colours to `~/.local/state/halfmoon/colours/kitty.conf` whenever you change the palette, or the wallpaper with Match on. Put this at the end of your `kitty.conf`, after any other theme:

```
include ${HOME}/.local/state/halfmoon/colours/kitty.conf
```

Open windows follow by themselves. Without halfmoon, the theme above that line stays.

The same colours are in `nvim.json` beside it, by name, for a Neovim theme to read. opencode follows the terminal with its `system` theme.

## The size of the apps

Halfmoon's own apps open as large as a new kitty window. Each time a floating kitty window opens, halfmoon takes over its size, on each computer apart. Before the first one, it works the size out from your `kitty.conf`. An app that needs more room opens at the smallest size it can use. You can still resize any of them.

## The Command Center

One app with a page for each: Settings, Phone, Screens, Sleep, Print, Shortcuts and System. Open it with the button at the top right of the control centre, or type its name or that of a page in the launcher. The arrow at the top folds its left side down to icons.

- **System** looks for updates without changing anything. *Update now* renews `flake.lock` and rebuilds in a terminal, where you type your password. If that fails, `flake.lock` goes back to what it was. It also shows what changed in each version, goes back to one, and removes old ones: those you tick under *Remove versions*, or all but the last few. For that and for going back, halfmoon asks for your password itself. What then runs as root is only `scripts/versions.sh`, as installed by NixOS, and it takes nothing but version numbers.
- **Screens** arranges your monitors. A change goes back by itself after 15 seconds unless you keep it. What you keep belongs to exactly the screens that are connected, and wins over the monitor lines in your Hyprland settings.
- **Phone** needs `halfmoon.phone = true;` in your NixOS configuration, and the KDE Connect app on the phone. It opens ports 1714 to 1764.

From a key: `qs ipc -c halfmoon call shell commandCenter`, or straight to a page with `phone`, `screens`, `sleep`, `printer`, `shortcuts`, `system` or `settings`.

## The den

Where you focus, and where Nival lives. The control centre shows a hill: drag along it to choose how long a round lasts (5 to 60 minutes), press the round button to start, and Nival walks to that spot while you work. Click the hill to go into the den. The launcher opens it too. Work and breaks alternate, silent while you work, and a routine can start it too. Each round that runs to its end counts, and brings furniture you can drag about. Nothing is lost when you skip a day. It is kept on this computer.

- *Walks on your desktop*, under its name: now and then it comes out from behind the half moon, walks along the tops of your windows, sits down, and goes home. It never goes over the window you are using, and stays home while you focus, in silent mode, on battery and in full screen. *Never* turns this off.
- Click it to pet it, drag it to pick it up, right-click it (or press for a moment) for a snowball. Throw that and it brings it back.
- From a key: `qs ipc -c halfmoon call shell den`, and `shell nival` calls it or sends it home.

## The warm light

Click the sun in the bar. It can go *by hand*, *with the sun* (from sunset to sunrise in the town of your weather) or at *set hours*: drag the dots for the times and the top for how warm it gets. The switch works at any moment, and holds until the plan changes by itself.

halfmoon runs `hyprsunset` for this, so do not start that yourself, and remove the profiles from `~/.config/hypr/hyprsunset.conf` if you have any: they would change the colours at their own times.

## The mixer

Everything that makes sound, in one graph. Low notes are on the left, high ones on the right. The filled shape is all you hear, and each app is a line of its own: click it below to light it up, and to choose where it plays.

- The curve with the dots is the **tone**. Drag a dot to raise or lower those notes, double-click it for 0, or take one of the four at the top. It works on the output in use and stays after a restart. When you raise some notes, the rest gets quieter instead, so nothing distorts.
- With a tone set, a small PipeWire filter runs (`lib/tone.conf`). With *Flat* there is none. It needs WirePlumber 0.5 or later, which NixOS has had since 24.05.
- The shape shows the sound before your speakers' volume, or you would see nothing at a low one.
- The curves are only listened to while the mixer is open, and nothing is recorded. The microphone of a Bluetooth headset is left alone, as listening to it would make the headset sound like a phone.

## The news

A short paper once a day, in English. Nival brings it, and a newspaper in the bar shows how many stories are left. It goes away when you are done; the launcher still opens the paper. It opens from there, from the launcher, or with `qs ipc -c halfmoon call shell news`.

- The gear in it holds everything: subjects, how many stories, from what time, which papers, and which model writes. You can add any paper that has a news feed.
- halfmoon reads the feeds and puts together what is about the same event. The model then writes from those articles only and has no tools while it does. A sentence with a number that is in none of the articles is taken out. It can still be wrong, so the papers are always one click away.
- It is made once a day: about a minute after your computer starts, or at the time you chose if that is still to come. If there is no internet yet, it tries again every ten minutes.
- Follow a story to have what is new about it first. After a month without news it is let go.
- On a laptop whose model runs on the processor, it waits for the charger. Without a model you get the papers' own words.
- Each computer makes its own paper. It is kept in `~/.local/state/quickshell/news.json`.
- When the paper is done, or you stop it, halfmoon takes your model out of the memory at once. Only if the assistant is open or answering does it stay, and then it leaves by itself a while after your last question.

## Printing

`halfmoon.nix` turns on CUPS, finds printers on the network (this opens the discovery port, UDP 5353) and by USB. `halfmoon.print = false;` leaves all of it out.

**Print** in the launcher, or right-click files in Files. Drop PDF, pictures or text; office files need LibreOffice (`libreoffice` in your packages). Printers from about 2013 on appear by themselves. If yours does not, add it by its address, and for an old one add its driver:

```nix
services.printing.drivers = [ pkgs.gutenprint pkgs.hplip ];
```

## The assistant

It needs a model that can use tools to act, and one that can see for pictures. The list of models says which "Does things" and which "Sees pictures".

- **It can:** switch the warm light, silent, stay awake, mute, Wi-Fi and Bluetooth; set volume, microphone and brightness; choose the sound device; control music; open and close apps; show workspaces; read and add to your calendar; check the computer; lock, log out, restart and shut down.
- **Click its name** at the top to give it another one, and to choose how it talks: a manner, how long the answers are, and your own words. This changes how it sounds, never what it may do.
- **Click the model's name** to change it. "Get ready when the panel opens" loads the model at once so the first answer comes sooner. Turn it off and nothing loads until you ask something.
- **Cloud models** are optional, under Cloud in the same list: Mistral, Claude, OpenAI, Gemini, OpenRouter, Ollama Cloud, or any address that speaks the OpenAI language.
  - You need a key from the service. It is kept in `~/.local/state/halfmoon/keys`, in a file only you can open, never in the settings. A link there to a secret from sops or agenix works too.
  - What you type, drop or show then goes to that service. The panel says so, and the model's name gets a cloud.
  - It cannot look at your calendar, files or open windows by itself unless you allow it. Everything else asks and refuses as with your own models.
  - Going from your own model to a cloud one in the same chat, what was said before is not sent.
- **Nival**, the little snow creature, shows what it is doing. It sits on the latest answer and looks up while it thinks, smiles when it has answered, shows a red mark when it waits for your yes, and sleeps while no model is loaded. Click the name above to give it your theme's colours, or hide it. It dresses for the season and a few feasts, and holds a watch while a timer runs. Its drawings are plain letters in `lib/nival.js`, so you can change them.
- **Quick question**: SUPER + SHIFT + A (`shell quick`) opens a box in the middle of the screen. Type and press Enter, Esc closes it. The start of a routine's name launches it, without using a model.
- **Memory** holds only what you ask it to remember. Read, change and delete it under Skills, Remember. It is kept with your events, so computers that share those share it too. It refuses passwords and bank details, and a cloud model does not get it unless you allow that.
- **Routines** are lists of its own skills under one name. Describe one, or use "Keep what is open". Also `qs ipc -c halfmoon call shell routine work`, for a key of its own.
- **NixOS help** searches the options and packages of the version you run, on this computer. The first package search after an update takes a minute or more. It gives you the line and never touches your configuration.
- **Skills**, at the top of the panel, lists all of it with examples to click.
- **Web search** goes through SearXNG, which runs on your computer and is reachable only from it. The search words still go to the search engines it asks. It reads only pages it found or links you typed, shows its sources, and asks first in a chat that holds your files, your calendar or something you copied. `halfmoon.search = false;` turns the service off.
- **The keyboard** goes to the assistant when it opens and stays there until you click elsewhere.
- **It can write text files**, only in folders you choose under Skills, Files, Choose the folders.
  - Every file is shown to you in full first, and is written only if you say yes.
  - "Never here" keeps it out of a folder, even inside an allowed one. Your whole home, hidden folders, system folders and links to other places can never be used.
  - It never overwrites without keeping the old version as `name (old)`, never makes a program, and never touches hidden files.
  - The writing runs in a sandbox (bubblewrap) that holds only the chosen folder. Without the sandbox it refuses.
  - Avoid choosing a folder whose files your system runs or builds, such as a NixOS configuration.
- **It can read files** in the folders you allow for reading, a separate list. It never sees hidden files, links, or a "Never here" folder.
- **It cannot** run commands, or move or delete files. The list is in `Skills.qml`.
- **Drop** up to five files or a piece of text into it, then ask. It reads text, code, PDF (40 pages), Word, and pictures if the model sees them. Only the first part of a long file fits. Carrying a file over the star opens the panel.
- **Closing** asks the app nicely, so it can still offer to save. It asks you first for a terminal, or for more than one window.
- **It asks first** before restarting, shutting down, logging out or turning Bluetooth off. In a chat that holds copied text, a picture or another calendar's events, it asks before most other actions too.
- **Chats** are saved on this computer, up to 100, in `chats.json` in `~/.local/state/quickshell`. They include text you had it explain. Pictures and the content of files are not kept.
- To explain part of the screen with a key: `qs ipc -c halfmoon call shell askScreen`

## Good to know

- Monitor: just type to search by name, command, user or number. A click on a program shows its processes. End asks it to close, Force does not ask, and what belongs to the system takes your password.
- Files is the file manager of every app: folders open in it, "Show in folder" goes there, and so do "Choose a file" and "Save as". Log out once after the first rebuild. This goes before a file chooser you had set up yourself, such as Yazi. Firefox needs `widget.use-xdg-desktop-portal.file-picker` set to `1` in `about:config`. If a folder still opens elsewhere, your own list decides: `xdg-mime default halfmoon-files.desktop inode/directory`. To leave all this out: `halfmoon.files = false;`.
- In Files, drag from an empty part, or from beside a name, to select with a box. Ctrl adds to what is selected. Drag a file by its picture or name to move it. With a finger, hold still for a moment first: moving at once scrolls, and letting go without moving opens the menu.
- In Files, Space shows a picture, PDF, text, a frame of a video or the size of a folder without opening it. The arrows go on to the next one. Right-click a folder to pin it to the side, a zip, tar, 7z or rar to extract it, anything else to compress it.
- Files never overwrites: a second `photo.png` becomes `photo (2).png`. Delete goes to the Trash. "Delete forever" in the right-click menu, or Shift + Delete, skips it and asks first. It refuses your home folder and never goes into another disk mounted inside.
- Clipboard history is stored on disk by cliphist. Passwords from a password manager are left out, but one you select and copy in a web page is not. "Clear all" empties it. Do not also start `wl-paste --watch cliphist store` yourself: that one could save them.
- Dragging files moves them. Hold Ctrl before you start to copy. Files from other apps are always copied.
- Notifications: only one program can receive them. If another one runs, the control centre names it and can take over until the next login. To make it last, remove that program from your configuration.
- Recordings go to `~/Videos`, without sound.
- To forget everything the shell remembers, delete `settings.json` in `~/.local/state/quickshell`. This also puts the lock back in practice mode.
