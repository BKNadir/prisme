# Prisme

[Lire en français](README.fr.md)

A small desktop environment for **Arch Linux**: the navigation of **Hyprland**, an interface written entirely in **Quickshell**, and everything needed to use a PC every day without going through the terminal. It is designed first for a convertible laptop, and works on a desktop PC too.

> **Work in progress.** It is usable every day, but there are still bugs and some parts may change.

![Desktop](docs/screenshots/desktop.webp)

## Why this project

Hyprland is a pleasure to navigate, but getting a complete desktop out of it often means putting everything together yourself. This is even more true on a convertible PC: an on-screen keyboard, screen rotation and a tablet mode are missing from most Linux desktops.

Prisme brings all of this together in a single environment, with three goals:

- **easy to install and maintain**: a single script, and updates from the bar;
- **functional before decorative**: what can be automated is;
- **customizable**: complete settings, editable shortcuts and scripts specific to each PC.

Most of the code was written with the help of AI. Development and testing are done on an **ASUS Zenbook Flip OLED (UX363EA)** and many VMs.

## Installation

You need Arch Linux already installed, an internet connection and an account that can use `sudo`.

```sh
curl -fsSL https://raw.githubusercontent.com/BKNadir/prisme/main/bootstrap.sh | bash
```

Or from the repository:

```sh
git clone https://github.com/BKNadir/prisme.git ~/dotfiles
~/dotfiles/install.sh
```

The script takes care of the rest. Its questions come first; once you have chosen, it asks for the password and goes on by itself until the end:

1. it asks whether you want the **Prisme login screen** or would rather keep yours;
2. it asks which programs to add (browser, office, chat, games, VPN…); nothing is added unless you choose it, and what is already installed is shown;
3. it installs the driver for the graphics card it detects;
4. it sets up the desktop and the boot animation;
5. it keeps a copy of your previous settings in `~/.dotfiles-backup-…`.

**Restart** when it is done, log in, and the desktop opens. If you kept your own login screen, choose Hyprland in its list. With no login screen at all, log in on the text console and type `start-hyprland`.

To change your mind about the login screen, run `install.sh` again: it asks the question again. It also asks whether you want the **Prisme custom terminal** (fastfetch banner and oh-my-posh bubbles in the theme colors): the old `~/.zshrc` is saved in `~/.dotfiles-backup-…` before being replaced, and is not modified afterwards unless you run `install.sh` again.

```sh
~/dotfiles/install.sh --apps   # choose other programs later
~/dotfiles/install.sh --gpu    # show the planned drivers without installing anything
```

### Updating

The updates icon in the bar also updates Prisme itself, straight from this repository. In a terminal:

```sh
prisme update
```

- Your settings are kept, and so are the files you changed: if you and the new version changed the same lines, nothing is updated and the file is named.
- New packages and system files are handled too. The password is only asked when they are needed, before anything changes.
- Only what changed is downloaded, and what was used to build a program is removed once it is installed.
- `prisme check` says if there is a new version, `prisme version` gives yours.

Installed before December 25, 2026? Do it by hand one last time: `cd ~/dotfiles && git pull && ./install.sh --links`.

### On Debian and Ubuntu

The script works with **apt**. On Debian 13 it enables the `trixie-backports` repository (Hyprland 0.55, Quickshell 0.3) and its priorities by itself; the rest comes from the Debian repositories. Ubuntu and later Debian releases follow the same path when Hyprland and Quickshell packages are available.

```sh
git clone https://github.com/BKNadir/prisme.git ~/dotfiles
~/dotfiles/install.sh
```

Hyprland 0.55 and Quickshell 0.3 are supported (newer options are switched off automatically). Nerd icon fonts are downloaded to `/usr/share/fonts/truetype/prisme-nerd` (for the desktop and the login screen) when no package provides them. Kernels and firmware stay on the stable release even when `trixie-backports` is enabled.

Tested in a virtual machine on **Debian 13.8 (trixie)**: full installation, Prisme login screen, Hyprland/Quickshell session, `qs-updates` (apt updates), `prisme update` (new packages through apt), zram, SSH, launcher and settings. Ubuntu has not been tried yet.

### On NixOS

Prisme installs as a NixOS module (requires **nixpkgs-unstable**: Hyprland 0.57+ with the Lua configuration, Quickshell 0.3).

In `configuration.nix`:

```nix
imports = [ /path/to/dotfiles/nixos/prisme.nix ];
prisme.enable = true;
prisme.user = "yourname";
# prisme.face = true;   # adds OpenCV for face unlock
```

Or with flakes: `inputs.prisme.url = "github:BKNadir/prisme";` and `imports = [ inputs.prisme.nixosModules.default ];`.

Then:

```sh
sudo nixos-rebuild switch
git clone https://github.com/BKNadir/prisme.git ~/dotfiles
~/dotfiles/install.sh --links
mkdir -p ~/Pictures/wallpaper && cp ~/dotfiles/wallpapers/*.jpg ~/Pictures/wallpaper/
```

Restart: the Prisme login screen appears (tested on NixOS unstable, nixpkgs of December 28, 2026). Packages come from NixOS; to update, change `nixpkgs` or `git pull` in `~/dotfiles`. `prisme update` is not used on NixOS; it serves Arch and Debian/Ubuntu.

### On an Arch that already has a desktop

The script was tested in a virtual machine on a plain Arch and on KDE, GNOME, Xfce and Hyprland installations. The previous desktop stays installed and can be chosen when you log in. Good to know:

- the previous login screen (SDDM, GDM, LightDM…) is only replaced if you ask for it, and it stays installed;
- PulseAudio and jack2 are replaced by PipeWire;
- GNOME's screen lock only works with GDM: with GNOME, it is better to keep your login screen;
- the Xfce Wayland session needs `labwc` to be installed.

## What it can do

### The desktop

- A bar made of islands: workspaces, clock, current music with its cover art, network, sound, battery, application icons that you can drag to reorder or hide. The Wi-Fi icon shows a 5G/6G mark on high bands and a small 6 or 7 badge for Wi-Fi 6/6E or Wi-Fi 7. Six bar styles are available in *Settings → Bar*, floating or attached to the top or bottom edge: islands, full size island, centered island, attached islands, attached full size island and attached centered island.
- **Window animations**: choose how windows open and close (Pop, Zoom, Fade, Slide, Unfold, None) with a live preview in *Settings → Appearance*.
- Launcher: the applications used most, all the others, and a search that also finds open windows, settings and, if wanted, files. A right click uninstalls an application. In Settings → Applications, choose its type (a centered launchpad or a start menu that unrolls from the left island), categories on the left or at the top, an icon grid or a list, whether to show the search field, and its open/close animation (unroll, zoom, fade, slide or none).
- Clipboard history, screenshots, notifications, screen lock.
- Notifications in eight looks (glass, neon, terminal, comic, ticket, sticky note, aurora, line) and eight movements, to choose in Settings → Notifications.
- Light, dark or **OLED** (pure black, set per screen, with burn-in protection; on those screens, the accent color turns pure white).
- Animated wallpaper picker, with six 4K 3D prism wallpapers with different shapes (triangle, hexagon, slab, wedge, pentagon, diamond cluster), each with its own layout and light angle. Accent color of your choice: the wallpaper's colors or a fixed palette; pure white on a screen in OLED mode. The full gallery opens in its own window, always floating (Super + T does not tile it).
- Six interface styles: glass, matte, neon, retro, minimal and aurora, in *Settings → Appearance*.
- **Icons on the right of the bar**: each one can be hidden, and dragged into another place. In *Settings → Bar*.
- **Startup applications**: those that set their own autostart (Steam, Discord…) are listed too, and a window minimized to the bar is still there at the next login. Steam and Discord start in the background, with their icon in the bar.
- **Compressed memory** (zram), from 0 to the memory of the PC: apps are not closed when it runs short. In *Settings → Storage*.
- **Terminal**: fastfetch welcome banner and oh-my-posh bubble prompt in the theme colors, with a detailed square multicolour ASCII logo for each distribution (Arch keeps its own Prisme art); offered at installation, old `~/.zshrc` backed up.
- Interface translated into **27 languages**.
- System fonts can be chosen (interface, icons, terminal), and the icon and cursor theme lists show previews.
- **Weather** in the central island, with an animated icon that follows the sky outside, and the next five days in its menu. City, unit, color or monochrome, animated or not: your choice.
- The **power button** opens a menu instead of switching the PC off at once.
- **Unlocking with the face** on PCs with an infrared camera, or **with a finger**, on the lock screen and the login screen; the finger can also replace the password of `sudo`. Optional; the password always keeps working.
- **Lock screen matching the login screen**, with a button to switch account (it closes the session and goes back to the login screen).
- Matching login screen, optional at installation, which also opens the other installed desktops.

The central island: calendar, player and weather. When the music comes from the phone, the audio-output icon buttons (speaker + phone / PC) appear under the player, as in the My Phone panel.

![Central island](docs/screenshots/island.webp)

The launcher (launchpad or start menu) and the clipboard history:

| ![Launcher](docs/screenshots/launcher.webp) | ![Clipboard history](docs/screenshots/clipboard.webp) |
|:---:|:---:|
| *Launcher (launchpad)* | *Clipboard history* |

The start menu type, unrolling from the left island, and its settings (Settings → Applications):

| ![Start menu](docs/screenshots/launcher-start.webp) | ![Launcher settings](docs/screenshots/settings-launcher.webp) |
|:---:|:---:|
| *Start menu* | *Launcher settings* |

The wallpaper picker:

![Wallpaper picker](docs/screenshots/wallpaper.webp)

The terminal (option offered at installation): fastfetch banner and oh-my-posh bubble prompt in the theme colors, with its detailed multicolour logo (here Debian):

![Terminal](docs/screenshots/terminal.webp)

The login screen:

![Login screen](docs/screenshots/greeter.webp)

It opens the other installed desktops too:

![Choice of the session](docs/screenshots/greeter-sessions.webp)

<details>
<summary><b>More of the desktop: notifications, help, power menu, lock screen, startup</b></summary>

| ![Notifications](docs/screenshots/notification.webp) | ![The bell of the bar](docs/screenshots/notification-bell.webp) |
|:---:|:---:|
| *Notifications* | *The bell of the bar* |

They come on the screen you are using, at the place you choose: a corner, or the middle of a side. Those of one application are stacked; push one to the side to close it. The ones you missed wait behind the bell of the bar until the end of the session.

![Every shortcut](docs/screenshots/help.webp)

![Power menu](docs/screenshots/power.webp)

![Lock screen](docs/screenshots/lock.webp)

![Startup](docs/screenshots/boot.webp)

</details>

### Settings

Everything is set in a single window: network and VPN, Bluetooth, printers, screens, sound, power and charge limit, keyboard, mouse, default and startup applications, accounts, storage, accessibility, shortcuts… Appearance includes the six window styles, accent palettes, window opening/closing animations (Pop, Zoom, Fade, Slide, Unfold, None) with a live preview, and the six bar styles.

The screenshots come from a test virtual machine with sample data: accounts, Wi-Fi networks, Bluetooth devices, printers, audio devices, apps and system information are fictional.

![Settings](docs/screenshots/settings-appearance.webp)

<details>
<summary><b>All settings pages</b></summary>

| ![Network and Internet](docs/screenshots/settings-network.webp) | ![Bluetooth](docs/screenshots/settings-bluetooth.webp) |
|:---:|:---:|
| *Network and Internet* | *Bluetooth* |
| ![My Phone](docs/screenshots/settings-phone.webp) | ![Remote access](docs/screenshots/settings-remote.webp) |
| *My Phone* | *Remote access* |
| ![Printers](docs/screenshots/settings-printers.webp) | ![Appearance](docs/screenshots/settings-appearance.webp) |
| *Printers* | *Appearance* |
| ![Wallpapers](docs/screenshots/settings-wallpaper.webp) | ![Notifications](docs/screenshots/settings-notifications.webp) |
| *Wallpapers* | *Notifications* |
| ![Bar](docs/screenshots/settings-bar.webp) | ![Sound](docs/screenshots/settings-sound.webp) |
| *Bar* | *Sound* |
| ![Screen](docs/screenshots/settings-screens.webp) | ![Power and battery](docs/screenshots/settings-power.webp) |
| *Screen* | *Power and battery* |
| ![Keyboard](docs/screenshots/settings-keyboard.webp) | ![Mouse and touchpad](docs/screenshots/settings-mouse.webp) |
| *Keyboard* | *Mouse and touchpad* |
| ![Tablet and touch](docs/screenshots/settings-tablet.webp) | ![Applications](docs/screenshots/settings-applications.webp) |
| *Tablet and touch* | *Applications* |
| ![Language, time and region](docs/screenshots/settings-language.webp) | ![Accounts and security](docs/screenshots/settings-accounts.webp) |
| *Language, time and region* | *Accounts and security* |
| ![Storage](docs/screenshots/settings-storage.webp) | ![System and updates](docs/screenshots/settings-system.webp) |
| *Storage* | *System and updates* |
| ![Accessibility](docs/screenshots/settings-accessibility.webp) | ![Shortcuts](docs/screenshots/settings-shortcuts.webp) |
| *Accessibility* | *Shortcuts* |
| ![Custom (Lua)](docs/screenshots/settings-custom.webp) | |
| *Custom (Lua)* | |

</details>

Common settings are also in the menus of the bar:

| ![Wi-Fi](docs/screenshots/wifi.webp) | ![Sound](docs/screenshots/sound-menu.webp) |
|:---:|:---:|
| *Wi-Fi* | *Sound* |
| ![System](docs/screenshots/system.webp) | ![Quick settings](docs/screenshots/quick-settings.webp) |
| *System* | *Quick settings* |

### Remote access

**Settings > Remote access** opens the PC to your other machines, and everything is off until you turn it on:

- **SSH**: a terminal on this PC. The keys that open it are listed there, to add or remove, and so are the ones this PC uses.
- **Remote desktop (RDP)**: the screen, with the keyboard, the mouse, the sound and the clipboard, from the client that comes with Windows or from any other. It has its own password, a message says when somebody is connected, and the screen locks when they leave. It uses [hypr-rdp](https://github.com/MuNeNICK/hypr-rdp), a young project built on the PC when you ask for it, which takes several minutes. Keep it to your own network, and go through a VPN from outside.

To go the other way, Remmina (RDP, VNC and SSH) is offered at installation. Once connected, the shortcuts of the desktop go to the other PC; the right Ctrl key gives them back.

### Sound

**Virtual channels** are off by default; switch them on in Settings → Sound. They are grouped in two categories, Wave Link style:

- **Playback**: each channel (System, Games, Chat, Browser, Media…) is an audio output device for your apps. Set what you hear and, for each recording channel, how much is sent into its mix. A recording channel can also be chosen among the outputs of a playback channel: its sound then goes to that recording channel like to a device.
- **Recording**: each channel is a virtual microphone ("Stream" by default) and its own playback device. In OBS or Discord, choose "Stream" as the microphone; you can add more recording channels and give them microphone inputs.

The **Applications** button of each playback channel shows how many apps use it. Click it to open the Applications window: the apps in the channel (with those playing now), a button to remove each, and a search to add other apps to the list.

A microphone **noise reduction** (Sound menu, under the microphone) removes the noise around you and what the PC plays, for every app that uses the usual microphone. It is off at first.

![Sound channels](docs/screenshots/sound-channels.webp)

![Sound channel applications](docs/screenshots/sound-channels-apps.webp)

### Built-in tools

Their windows have buttons to minimize to the bar (`Super + X`) and for full screen (`Super + F`), beside the cross.

- **Files**: tabs, two panes, drag and drop, network shares (SMB, NFS, SFTP, FTP, WebDAV) and the phone's storage.
  - **Views**: one view menu for the detailed list (columns chosen among size, extension, type, MIME type, permissions, mode, owner, group, user/group ID, links, modified, created, accessed, changed dates, link target and inode), small icons and large icons; pictures and videos show as thumbnails when a preview can be made.
  - **Trash**: delete an item permanently or empty the whole trash from the file manager.
  - **Preview**: one click on a file shows what it holds beside the list: pictures, videos, music, PDF, text and code, Word, Excel, PowerPoint, OpenDocument, e-books, fonts, archives. Drag its edge to change its width; `F3` hides or shows it. Previews and thumbnails are cached in memory and in `~/.cache/prisme/peek` (up to 256 MB), so they appear immediately next time.
  - **Archives**: opens zip, 7z, rar, tar.* and others, creates zip, 7z and tar.gz, with a password if wanted.
  - **Copy, move and delete**: a progress bar appears at the top of the window, with a cancel button after confirmation.
  - **Save As / Open**: applications going through the desktop portal use the chooser derived from Files instead of the GTK one.
- **Calculator** with functions, variables and graphs.
- **Task manager**.
- **Updates** from the bar: Prisme itself, pacman, AUR, Flatpak and Snap, with the reason when a package fails.

![Files](docs/screenshots/files.webp)

![Calculator](docs/screenshots/calculator.webp)

![Graph](docs/screenshots/graph.webp)

![Task manager](docs/screenshots/tasks.webp)

### Face and fingerprint

The page only appears on a PC that has an infrared camera or a supported fingerprint reader. Nothing is on until you add a face or a finger, and the password always keeps working.

- **Face**: for the lock screen and the login screen. The window guides you, with the picture of the camera, and asks for your password first. No picture is kept, only numbers that stay on the PC. After five unknown faces, only the password is left.
- **Finger**: for the lock screen and the login screen, and for `sudo` in the terminal if you turn it on. At login, the keyring unlocks automatically with the saved key (Settings → Accounts). After ten seconds or two wrong fingers, `sudo` asks for the password.

![Face and fingerprint](docs/screenshots/settings-identity.webp)

> The face is convenient, not safer than a password: a well printed photo or someone who looks like you may be accepted.

### Tablet and convertible

- Automatic switch to tablet mode when the screen is folded, with a larger interface.
- Full **on-screen keyboard**, with Ctrl, Alt, Super, AltGr and the arrow keys.
- Automatic rotation of the screen, touch and stylus, with an assistant that learns how your PC folds and turns.
- The PC's own keyboard and touchpad are turned off while the screen is folded.
- **Lid closed with another screen**: the laptop's screen and the rotation turn off, and you have five seconds to click or press a key and go on. Otherwise the PC locks and goes to sleep. When it is kept awake, it only locks. Settings → Power changes that time, or turns the question off: the PC then stays on.
- **Video playing**: the PC does not lock, turn the screen off or go to sleep while a full-screen window or a video player that can be seen is playing sound, even if the player does not ask for it.

![On-screen keyboard](docs/screenshots/keyboard.webp)

![Portrait](docs/screenshots/portrait.webp)

The assistant asks you to fold and turn the PC, and learns its sensors from it:

<details>
<summary><b>The calibration, step by step</b></summary>

| ![1. Start](docs/screenshots/calibration-1.webp) | ![2. Fold the screen](docs/screenshots/calibration-2.webp) | ![3. Hold it in landscape](docs/screenshots/calibration-3.webp) |
|:---:|:---:|:---:|
| *1. Start* | *2. Fold the screen* | *3. Hold it in landscape* |
| ![4. Turn it](docs/screenshots/calibration-4.webp) | ![5. Check the direction](docs/screenshots/calibration-5.webp) | ![6. Turn it over](docs/screenshots/calibration-6.webp) |
| *4. Turn it* | *5. Check the direction* | *6. Turn it over* |
| ![7. Try it](docs/screenshots/calibration-7.webp) | ![8. Unfold](docs/screenshots/calibration-8.webp) | ![9. Done](docs/screenshots/calibration-9.webp) |
| *7. Try it* | *8. Unfold* | *9. Done* |

</details>

### My Phone

Links an Android phone to the desktop, in the manner of Link to Windows: notifications, messages, calls, contacts, photos, the phone's apps and screen, file sending, clipboard, music, and a hotspot you can turn on from the PC. The phone's audio output can be chosen at any time from the My Phone panel or the central island, even with no music playing: **speaker + phone** (on the phone or its headset) and **speaker + PC** (on the PC) icon buttons; the active option is coloured, the inactive one is grey with a muted speaker. While its music is heard on the PC, both share one volume: changing one changes the other.

|    ![Home](docs/screenshots/my-phone.webp)     | ![Messages](docs/screenshots/my-phone-messages.webp) | ![Notifications](docs/screenshots/my-phone-notifications.webp) |
| :--------------------------------------------: | :--------------------------------------------------: | :------------------------------------------------------------: |
|                     *Home*                     |                      *Messages*                      |                        *Notifications*                         |
| ![Calls](docs/screenshots/my-phone-calls.webp) |   ![Photos](docs/screenshots/my-phone-photos.webp)   |          ![Apps](docs/screenshots/my-phone-apps.webp)          |
|                    *Calls*                     |                       *Photos*                       |                             *Apps*                             |

The screenshots use a demo phone: names and numbers are fictional. The home screen shows the players and the audio-output selector (speaker + phone / speaker + PC).

It needs the "Link to Windows" app on the phone and a Microsoft account. This part is written in Rust, in `my-phone/`. It has been tried with few phones so far. This project is not affiliated with Microsoft.

### The Custom area

Every PC has its quirks. A Lua file dropped in `~/.config/hypr/custom/` adds a feature, which can be turned on or off in *Settings → Custom*. These files stay on your PC and are never sent to the repository.

For example: turning on a touchpad's illuminated number pad.

## Useful shortcuts

| Keys | Action |
|---|---|
| `Super + H` | Help: every shortcut |
| `Super + Enter` | Terminal |
| `Super + D` | Launcher |
| `Super + E` | Files |
| `Super + M` | Music player: opens the default one, or shows / hides those in the background |
| `Super + C` | Calculator |
| `Super + V` | Clipboard history |
| `Super + I` | Settings |
| `Super + W` | Wallpaper |
| `Super + Q` | Close the window |
| `Super + Shift + S` | Capture an area |
| `Super + L` | Lock |
| `Super + Ctrl + K` | Next keyboard layout |
| `Super + Ctrl + Q` | Power menu |
| `Ctrl + Shift + Esc` | Task manager |

They can be changed in *Settings → Shortcuts*.

Several keyboards can be set up in *Settings → Keyboard*, from the list or by pressing a few keys to recognise them. The shortcuts keep their place on all of them (the number row stays the workspaces on AZERTY as on QWERTY), only the letters follow the layout, and the help shows the right keys.

## Known limits

- Arch Linux, Arch-based distributions (pacman), Debian/Ubuntu (apt) and NixOS (nixpkgs-unstable) for now.
- Tested on little hardware: NVIDIA cards and other convertible PCs have not been tried yet.
- Face unlocking has been tried on one PC only, and fingerprints only with a simulated reader.
- Debian/Ubuntu: Hyprland 0.55 and Quickshell 0.3 come from the repositories (backports on Debian); the remote desktop `hypr-rdp` exists on Arch only (AUR).

## Contributing

All help is welcome, with or without AI: bug reports, fixes, translations, ideas. Open an [issue](https://github.com/BKNadir/prisme/issues) or a pull request.

Just say which PC you have and how you tested your change.

## Thanks

- [Hyprland](https://hypr.land) and [Quickshell](https://quickshell.org), without which none of this would exist.
- [qs-wallpaper-picker](https://github.com/magetsu002/qs-wallpaper-picker) by magetsu002, whose look inspired the wallpaper picker.
- [Open-Meteo](https://open-meteo.com), which provides the weather data.
- [OpenCV](https://opencv.org) and its [models](https://github.com/opencv/opencv_zoo), which recognize the face, and [fprintd](https://fprint.freedesktop.org), which reads the fingers.
