# My Hyprland dotfiles

Personal Arch Linux desktop configuration built around Hyprland and
[illogical-impulse Quickshell](https://github.com/end-4/dots-hyprland).

## Highlights

- Hyprland Lua configuration and custom keybindings
- Quickshell bars, sidebars, launcher, widgets, and settings
- Native Google Tasks sidebar using a local Desktop OAuth authorization
- `Super+Z` Gemini answer for highlighted text, with screen-question fallback
- Delayed lid handling: suspend only after the lid stays closed for 15 seconds
- Kitty, Foot, Zsh, Fastfetch, Fuzzel, Rofi, Dunst, and related UI configs
- Custom GTK4 macOS-style Finder default file manager with macOS folder icons,
  SF Pro Display labels, drag-reorderable sidebar, and rich context menus
- Quickshell glass UI with detailed resource popup and low-power Wi-Fi fix helper

## Install

Review the files before applying them. From the repository root, copy the
configuration you want into your home directory, for example:

```bash
rsync -av --dry-run .config/hypr/ ~/.config/hypr/
rsync -av --dry-run .config/quickshell/ ~/.config/quickshell/
```

Remove `--dry-run` only after checking the proposed changes.

The main shell requires Hyprland, Quickshell, and the programs referenced by
the configuration. The embedded task integration additionally uses the Google
Tasks API. Enable the delayed lid behavior after copying the files:

```bash
systemctl --user daemon-reload
systemctl --user enable --now lid-suspend-delay.service
```

## Private data

Credentials, API keys, OAuth tokens, browser data, histories, and generated
runtime state are intentionally excluded. Configure accounts and secrets
locally after installation.

## Installed apps / helpers

- **OpenFOAM 14** (native ARM64 prebuilt) at `~/OpenFOAM/openfoam14`; run
  `openfoam foamRun ...` / `openfoam blockMesh ...` or source
  `~/OpenFOAM/openfoam14/etc/bashrc`.
- **MetaTrader 5** via Wine ARM64EC (`lacamar/wine-arm64ec`) in `~/.mt5`;
  launcher `metatrader5`, icon + desktop entry included.
- **TradingView Desktop** 4.0.0 x86_64 via FEXBash with scale 1.25 and
  low-memory flags; launcher, icon + desktop entry included; maximized by
  Hyprland rule for class `tradingview`.
- **Balatro** downloaded through Steam (app 2379780); `/etc/gai.conf` prefers
  IPv4 so Steam downloads are fast on this network.
- **Finder:** 6-dot color picker at the bottom of context menus (blue, orange,
  yellow, green, red, purple), orange default folder color, blue->orange->yellow
  color-priority sorting, colored dot before name, instant sidebar clicks,
  drag ghosts + drop highlighting for files/folders/sidebar rows.
- **Resources popup:** descending CPU/RAM including Other apps / System &
  cache, content padding centred inside popup, anchored under the resources
  pill.
- **Performance/cleanup:** Firefox user.js memory tuning, TradingView low-heap/
  small-cache flags, journald 200MB cap, sysctl swappiness=10/vfs=50/dirty
  ratios, IPv4 preference, package/browser/npm/cargo/trash/old-backup cleanup
  and unused font-weight trimming.
