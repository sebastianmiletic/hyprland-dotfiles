<div align="center">
  <h1>Hyprland on Apple Silicon</h1>
  <p>My everyday desktop on a 13-inch M4 MacBook Air</p>
  <p><strong>Aurora Fedora Remix 45</strong> &nbsp;·&nbsp; Hyprland 0.56.2 &nbsp;·&nbsp; Quickshell 0.3.2 &nbsp;·&nbsp; Kitty + Zsh</p>
  <p><a href="#gallery">Gallery</a> &nbsp; / &nbsp; <a href="#trackpad">Trackpad</a> &nbsp; / &nbsp; <a href="#shortcuts">Shortcuts</a> &nbsp; / &nbsp; <a href="#setup">Setup</a> &nbsp; / &nbsp; <a href="#configuration-map">Files</a></p>
</div>

[![Desktop with a floating glass bar and silver Audi R26 concept wallpaper](docs/screenshots/desktop.webp)](docs/screenshots/desktop.webp)

I use the trackpad to move between desktops, pull in the side panels and rearrange windows. The bar shows the largest app on each workspace. An empty desktop gets a dot. The right panel keeps quick controls, notifications and my class timetable together.

## Gallery

Select any screenshot to open it at the original 2560 × 1664 resolution.

| Quick settings · Notifications · Classes | Launcher · Inline calculator |
| :---: | :---: |
| [![Right sidebar with notification history above the class calendar](docs/screenshots/sidebar.webp)](docs/screenshots/sidebar.webp) | [![Launcher calculating the logical display width](docs/screenshots/calc.webp)](docs/screenshots/calc.webp) |
| **Five desktops · One row** | **Kitty · Fastfetch** |
| [![One strip of five workspace previews with the active desktop outlined](docs/screenshots/overview.webp)](docs/screenshots/overview.webp) | [![Kitty running Fastfetch on the M4 MacBook Air](docs/screenshots/terminal.webp)](docs/screenshots/terminal.webp) |

<details>
<summary>Session menu</summary>

[![Keyboard-navigable session controls](docs/screenshots/session.webp)](docs/screenshots/session.webp)

</details>

The sidebar screenshot uses the empty notification view and a generic Wi-Fi label for privacy. On the desktop, the scrollable list shows real notifications, with Do Not Disturb and Clear All in its header. Import an <code>.ics</code> timetable under **Settings → Productivity** to populate Classes.

## Trackpad

| Gesture | Action |
| --- | --- |
| Two fingers from the top left, swipe right | Open the left panel |
| Two fingers from the top right, swipe left | Open quick settings, notifications and Classes |
| Two fingers toward the open panel’s outer edge | Close that panel |
| Three fingers, drag | Move a window |
| Three fingers, pinch | Toggle fullscreen |
| Four fingers, swipe horizontally | Switch desktops |
| Four fingers, swipe up or down | Toggle the five-desktop overview |

In the overview, drag a window onto another desktop or click a preview to focus it. The strip follows the current group of five. Corner swipes use the outer 30% of the trackpad’s top 35%. A short flick near either edge is enough.

## Shortcuts

| Keys | Action |
| --- | --- |
| <kbd>Super</kbd> + <kbd>Space</kbd> | Search apps, run a command or calculate |
| <kbd>Super</kbd> + <kbd>Enter</kbd> | Open a terminal |
| <kbd>Alt</kbd> + <kbd>W</kbd> | Browse wallpapers |
| <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>1–9</kbd> | Focus a workspace |
| <kbd>Command</kbd> + <kbd>1–9</kbd> | Select that exact Firefox tab, including tab 9 |
| <kbd>Command</kbd> + <kbd>Shift</kbd> + <kbd>4</kbd> | Capture a screen region |
| <kbd>Super</kbd> + <kbd>L</kbd> | Lock the screen |
| <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>Backspace</kbd> | Open the session menu |

The [keyd map](.config/keyd/default.conf) translates the Mac keyboard’s Command key. Exact tab selection also uses the [Firefox AutoConfig files](.config/firefox-autoconfig). Without keyd, use the [Hyprland bindings](.config/hypr/custom/keybinds.lua) directly.

## Setup

This is a snapshot of my laptop. Start with the pieces you want and keep a backup of your existing configuration. The shell is based on [end-4’s illogical-impulse](https://github.com/end-4/dots-hyprland).

1. **Check your desktop stack.** I use the Lua version of Hyprland, Quickshell with Qt 6 and Kirigami, Python 3, Kitty, Zsh, Material Symbols and a Nerd Font. Individual widgets also call tools such as NetworkManager, WirePlumber, brightnessctl, grim and slurp.
2. **Adjust the machine settings.** [monitors.lua](.config/hypr/monitors.lua) sets my built-in display to 2560 × 1664 at scale 1.6. Change the output name and scale for your display. Set a local wallpaper in [config.json](.config/illogical-impulse/config.json). The Audi R26 wallpaper is pictured here and is not bundled.
3. **Review the changes.** These commands preview the three core directories without modifying your configuration.

```bash
git clone https://github.com/sebastianmiletic/hyprland-dotfiles.git
cd hyprland-dotfiles
for dir in hypr quickshell illogical-impulse; do
    rsync -ani ".config/$dir/" "$HOME/.config/$dir/"
done
```

4. **Copy selected files.** After backing up, use `rsync -ai` in place of `rsync -ani` for the directories you want. Review absolute paths and shortcuts to local programs, especially `/home/seba` and `~/Coding/Astra`. My personal assistant and its services are separate projects.
5. **Start the shell.** The Hyprland startup config runs the command below. Run it manually only if the shell is not already running.

```bash
QT_SCALE_FACTOR=1 QT_AUTO_SCREEN_SCALE_FACTOR=0 qs -c ii
```

### Optional machine-specific files

- **Corner gestures** use [sidebar-swipes.py](.config/quickshell/ii/scripts/sidebar-swipes.py) and the [trackpad rule](system/udev/rules.d/72-seba-trackpad.rules). The rule grants the named user read access to the Apple MTP trackpad. Review the username and device name before using it. The shell stops its listener while locked.
- **Authentication** examples live in [system/pam.d](system/pam.d). My sudo configuration uses the Fedora password stack. The desktop dialog accepts a password first and has a fingerprint button. PAM files depend on the distribution and installed modules. Replacing your system files blindly can lock you out.
- **Firefox** has a profile-specific [user.js](.config/mozilla/firefox/r0eul1m4.default-release/user.js) and privileged AutoConfig scripts. Review these separately, along with the Firefox automation setting in [custom/env.lua](.config/hypr/custom/env.lua). Skip the automation setting unless you use it.
- **Lid handling** pairs [logind settings](system/logind.conf.d) with the [delayed suspend service](.config/systemd/user/lid-suspend-delay.service). Review both before enabling the service.

## Configuration map

| Path | What to change |
| --- | --- |
| [Hyprland](.config/hypr/hyprland.lua) · [Custom overrides](.config/hypr/custom) | Displays, gestures, keybindings, window rules and startup |
| [Shell](.config/quickshell/ii/shell.qml) · [Preferences](.config/illogical-impulse/config.json) | Panels, theme, wallpaper and widgets |
| [Bar](.config/quickshell/ii/modules/ii/bar) · [Overview](.config/quickshell/ii/modules/ii/overview) | Workspace icons, window previews and animations |
| [Right sidebar](.config/quickshell/ii/modules/ii/sidebarRight) | Quick toggles, resource meters, notification history and class schedule |
| [Kitty](.config/kitty) · [Zsh](.zshrc) · [Fastfetch](.config/fastfetch) | Terminal, shell and system information |
| [Finder](.local/bin/finder) · [Desktop entries](.local/share/applications) | File manager and application launchers |

Account credentials, browser sessions, notification history and personal calendars stay local.
