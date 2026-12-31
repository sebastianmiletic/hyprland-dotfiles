-- Cursor, touchpad, automount, and device startup fixes
hl.on("hyprland.start", function ()
    -- Signal readiness and export WAYLAND_DISPLAY / HYPRLAND_INSTANCE_SIGNATURE
    -- to systemd and D-Bus when launched via the "Hyprland (UWSM)" SDDM entry.
    hl.exec_cmd("uwsm finalize")

    -- Astra voice assistant daemon (wake word "Astra" + double-tap Command).
    -- (disabled) Astra daemon autostart — start manually with ~/Coding/Astra/bin/astra daemon start
    -- hl.exec_cmd("$HOME/Coding/Astra/bin/astra daemon start >/dev/null 2>&1")

    -- Settings UI is started on demand (toggle-settings.sh) to save ~300 MB RAM.
    -- hl.exec_cmd("II_SETTINGS_PRELOAD=1 qs -p ~/.config/quickshell/ii/settings.qml -d &")

    -- Force software cursor (nuclear fix for invisible cursor)
    hl.exec_cmd("hyprctl keyword cursor:no_hardware_cursors true")

    -- Reset cursor theme and size (Adwaita is installed; original used Bibata)
    hl.exec_cmd("hyprctl setcursor Adwaita 24")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita' 2>/dev/null || true")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null || true")

    -- Ensure env is exported for child processes
    hl.exec_cmd("export XCURSOR_THEME=Adwaita; export XCURSOR_SIZE=24")

    -- Explicitly enable wacom finger/pen if present
    hl.exec_cmd("hyprctl keyword device:wacom-hid-4a0d-finger:enabled true 2>/dev/null || true")
    hl.exec_cmd("hyprctl keyword device:wacom-hid-4a0d-pen:enabled true 2>/dev/null || true")

    -- USB automount (udiskie) -- shows USB devices in Nautilus
    hl.exec_cmd("udiskie --no-notify --smart-tray &")

    -- Quickshell II's built-in agent + custom PolkitContent.qml own password
    -- dialogs; don't race it with a second agent.
    -- hl.exec_cmd("/usr/libexec/hyprpolkitagent &")

    -- Default browser available on this machine
    hl.exec_cmd("xdg-settings set default-web-browser firefox.desktop 2>/dev/null || true")
end)

-- ===== Remember size + position of floating file manager windows =====
local geometry_classes = {
    ["org.gnome.Nautilus"] = "nautilus",
    ["com.sebastian.Finder"] = "finder",
}
local function geometry_file(id)
    return os.getenv("HOME") .. "/.config/hypr/window-geometry-" .. id .. ".txt"
end
local function save_geometry(win)
    local id = geometry_classes[win.class]
    if not id then return end
    pcall(function()
        if not win.at or not win.size then return end
        local f = io.open(geometry_file(id), "w")
        if f then
            f:write(string.format("%d %d %d %d\n", win.at.x, win.at.y, win.size.x, win.size.y))
            f:close()
        end
    end)
end
local function restore_geometry(win)
    local id = geometry_classes[win.class]
    if not id then return end
    pcall(function()
        local f = io.open(geometry_file(id), "r")
        if f then
            local x, y, w, h = f:read("*n", "*n", "*n", "*n")
            f:close()
            if x and y and w and h then
                hl.dispatch(hl.dsp.window.resize({ window = win, x = w, y = h, relative = false }))
                hl.dispatch(hl.dsp.window.move({ window = win, x = x, y = y, relative = false }))
                return
            end
        end
        hl.dispatch(hl.dsp.window.resize({ window = win, x = 1180, y = 760, relative = false }))
        hl.dispatch(hl.dsp.window.center({ window = win }))
    end)
end
hl.on("window.open", function(win)
    if geometry_classes[win.class] then
        hl.timer(function()
            pcall(function() if win.mapped then restore_geometry(win) end end)
        end, { timeout = 120, type = "oneshot" })
    end
end)
hl.on("window.close", function(win)
    if geometry_classes[win.class] then save_geometry(win) end
end)

-- ===== Workspace swipe gap rule =====
-- Keep empty workspaces alive for horizontal swipe: a single-slot gap between
-- occupied workspaces (gap of 1) plus one empty desktop immediately to the
-- left of the leftmost occupied workspace, so swiping left from it always
-- lands on a desktop. Gaps of 2+ stay absent and are skipped to the next
-- occupied workspace by Hyprland's built-in m+1/m-1 swipe.
local workspace_gap_sync = HOME .. "/.config/hypr/custom/scripts/workspace-gap-sync.py"
local function sync_workspace_gaps()
    hl.exec_cmd(workspace_gap_sync)
end
hl.on("hyprland.start", function() sync_workspace_gaps() end)
for _, ev in ipairs({
    "window.open",
    "window.close",
    "window.destroy",
    "window.move_to_workspace",
    "workspace.created",
    "workspace.removed",
}) do
    hl.on(ev, function() sync_workspace_gaps() end)
end

