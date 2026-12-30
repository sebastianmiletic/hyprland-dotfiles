-- App scaling (1.25x for GTK/Qt/EFL apps) is disabled here because this
-- MacBook panel already runs at native 2.0 output scale in monitors.lua.
-- (Keeping the original 1.25x env would double-scale GTK/Qt apps to 2.5x.)
-- hl.env("GDK_SCALE", "1.25")
-- hl.env("GDK_DPI_SCALE", "1.25")
-- hl.env("QT_SCALE_FACTOR", "1.25")
-- hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1.25")
-- hl.env("ELM_SCALE", "1.25")

-- Nuclear cursor fix: force software cursors BEFORE hyprland init
hl.env("WLR_NO_HARDWARE_CURSORS", "1")

-- Keep existing envs
local home_dir = os.getenv("HOME")
local current_path = os.getenv("PATH") or "/usr/local/bin:/usr/bin:/bin"
if not current_path:find(home_dir .. "/.local/bin", 1, true) then
    hl.env("PATH", home_dir .. "/.local/bin:" .. home_dir .. "/.opencode/bin:" .. current_path)
end
local xdg_data_dirs_old = os.getenv("XDG_DATA_DIRS") or ""
hl.env("XDG_DATA_DIRS", home_dir .. "/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:/usr/local/share:/usr/share:" .. xdg_data_dirs_old)
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("XDG_MENU_PREFIX", "gnome-")
hl.env("ILLOGICAL_IMPULSE_VIRTUAL_ENV", home_dir .. "/.local/state/quickshell/.venv")

-- GTK 4.24 requests an empty blur region via ext-background-effect-v1,
-- which makes Hyprland 0.56 skip backdrop blur; hiding this protocol from GTK
-- restores normal Hyprland window blur for Finder/Nautilus and other GTK4 apps.
hl.env("GDK_WAYLAND_DISABLE", "ext_background_effect_manager_v1")
