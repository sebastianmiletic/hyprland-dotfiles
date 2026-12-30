# My Hyprland dotfiles

Personal Linux desktop configuration built around **Hyprland** and
[illogical-impulse Quickshell](https://github.com/end-4/dots-hyprland),
currently running on **Fedora Asahi Remix (Fedora 45, aarch64) on an Apple
Silicon MacBook Air** (eDP-1 2560×1664 at scale 1.6, notch-aware bar).

## Highlights

- Monochrome dark glass setup: separate transparent/blurred bar pills around
  the notch, matching resources hover popup, glass app launcher and lock screen
- Hyprland Lua configuration, custom keybinds, window/layer rules, Lua geometry
  persistence for Nautilus/Finder, and 4-finger swipe-up Mission Control
  workspace overview (`WorkspaceOverview.qml`)
- Quickshell II shell with lightweight resources popup (CPU/RAM/Swap/GPU and
  top processes), Sydney weather, live sysfs battery time-to-empty estimator,
  glass lock screen with music controls, and glass notification popup
- macOS-style Command shortcuts via `keyd` (`[cmd]` layer emits pure Ctrl+key /
  pure Super+key): Command+1…9 switch browser tabs, Command+W closes tabs even
  if pinned (Firefox autoconfig), Command+L locks, Command+E opens Nautilus,
  Option+W toggles the Serpantinum-style pocket-dots wallpaper picker
- Desktop notifications via Quickshell (`org.freedesktop.Notifications`) plus
  `download-notify.service` watching `~/Downloads` for finished downloads;
  Firefox `user.js` enables native system/browser notifications
- Night Light via `hyprsunset` (Hyprland CTM control), installed separately
  from the Fedora/Copr package
- Native Google Tasks sidebar, XDG portals, SDDM autologin to Hyprland
- Kitty, Foot, Zsh, Fastfetch, Fuzzel, Rofi, Dunst, and related UI configs

## Install

Review the files before applying them. From the repository root, copy the
configuration you want into your home directory, for example:

```bash
rsync -av --dry-run .config/hypr/ ~/.config/hypr/
rsync -av --dry-run .config/quickshell/ ~/.config/quickshell/
rsync -av --dry-run .config/keyd/ ~/.config/keyd/
rsync -av --dry-run .config/systemd/ ~/.config/systemd/
```

Remove `--dry-run` only after checking the proposed changes. System-level pieces
that live outside `$HOME` are staged here for reference:

- `keyd`: copy `.config/keyd/default.conf` to `/etc/keyd/default.conf` and
  restart `keyd`
- Firefox autoconfig: copy `.config/firefox-autoconfig/*` into
  `/usr/lib64/firefox/` (`firefox.cfg` and `defaults/pref/autoconfig.js`)
- Hyprland/SDDM/keyd system scripts and notes are documented in
  `~/Desktop/HYPRLAND-DOTFILES-SETUP.md` on the installed machine

Enable the user services after copying:

```bash
systemctl --user daemon-reload
systemctl --user enable --now lid-suspend-delay.service download-notify.service
```

The main shell requires Hyprland, Quickshell, `keyd`, `hyprsunset`, and the
programs referenced by the configuration. Night Light needs the `hyprsunset`
package (on Fedora from the `mineiro/hyprland` Copr); Firefox's glass styling
and memory/notification prefs come from the profile `user.js` and
`chrome/userChrome.css` plus the system autoconfig.

## Private data

Credentials, API keys, OAuth tokens, browser data, histories, and generated
runtime state are intentionally excluded. Configure accounts and secrets
locally after installation.
