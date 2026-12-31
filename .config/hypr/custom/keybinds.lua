local hyprScripts = "$HOME/.config/hypr/hyprland/scripts"
local qsIsAlive = "pidof qs quickshell >/dev/null"

-- Super+Space toggles the overview (what used to show on just Super)
hl.bind("SUPER + Space", hl.dsp.global("quickshell:overviewWorkspacesToggle"), { description = "Shell: Toggle overview" })

-- Disable old double-tap Super search (override with no-op)
hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd("true"))
hl.bind("SUPER + SUPER_R", hl.dsp.exec_cmd("true"))

-- Browser moved to Super+B
hl.bind("SUPER + B", hl.dsp.exec_cmd("~/.config/hypr/hyprland/scripts/launch_first_available.sh 'brave' 'brave-browser' 'google-chrome-stable' 'zen-browser' 'firefox' 'chromium' 'microsoft-edge-stable' 'opera' 'librewolf'"), { description = "App: Brave browser" })

-- Command+W: close the active tab inside any browser (never opens the
-- wallpaper manager). Command+L: lock the session immediately.
hl.unbind("SUPER + W")
hl.bind("SUPER + W", hl.dsp.exec_cmd("$HOME/.config/hypr/scripts/cmd-w.sh"), { description = "Browser: Close tab" })
hl.unbind("SUPER + L")
hl.bind("SUPER + L", hl.dsp.exec_cmd("qs -c ii ipc call lock activate >/dev/null 2>&1 || loginctl lock-session"), { description = "Session: Lock" })

-- Option+W: toggle the pocket-dots coverflow wallpaper manager.
hl.bind("ALT + W", hl.dsp.exec_cmd("$HOME/.config/hypr/scripts/wallpaper-picker.sh"), { description = "Wallpaper: Toggle picker" })

-- Answer highlighted text when available; otherwise answer what is on screen.
hl.bind("SUPER + Z", hl.dsp.global("quickshell:screenAnswer"), { description = "AI: Answer selection or screen question" })

-- Alt+Tab window cycling
hl.bind("ALT + Tab", hl.dsp.exec_cmd("hyprctl dispatch cyclenext"), { description = "Window: Cycle next" })
hl.bind("SHIFT + ALT + Tab", hl.dsp.exec_cmd("hyprctl dispatch cyclenext prev"), { description = "Window: Cycle previous" })

-- Force cursor / mouse / trackpad reset
hl.bind("CTRL + SUPER + C", hl.dsp.exec_cmd("$HOME/.config/hypr/custom/scripts/reset-cursor.sh"), { description = "System: Reset cursor" })

-- ===== Keyd / MacBook parity additions =====
-- keyd feeds Command+letter to apps as Ctrl+letter (and Command+Q as Alt+F4).
-- These Alt/Ctrl+Alt bindings keep the most important window-manager and
-- shell actions reachable from the Mac keyboard.

-- Fullscreen / maximize / float
hl.bind("ALT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { description = "Window: Fullscreen" })
hl.bind("ALT + SHIFT + F", hl.dsp.window.float({ action = "toggle" }), { description = "Window: Float/Tile" })
hl.bind("ALT + D", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), { description = "Window: Maximize" })

-- App shortcuts (Command+E is translated to Super+E by keyd)
hl.unbind("SUPER + E")
hl.bind("SUPER + E", hl.dsp.exec_cmd(fileManager), { description = "App: Finder" })
hl.bind("CTRL + ALT + E", hl.dsp.exec_cmd(fileManager), { description = "App: Finder" })
hl.bind("CTRL + ALT + Return", hl.dsp.exec_cmd(terminal), { description = "App: Terminal" })

-- Clipboard overview
hl.bind("CTRL + ALT + V", hl.dsp.global("quickshell:overviewClipboardToggle"), { description = "Shell: Toggle clipboard overview" })

-- Workspaces: Command+1..9 is reserved for browser tabs, so use Ctrl+Alt+digits
for i = 1, 10 do
    local key = tostring(i % 10)
    hl.bind("CTRL + ALT + " .. key, function()
        hl.dispatch(hl.dsp.focus({ workspace = workspace_in_group(i) }))
    end, { description = "Workspace: Focus " .. i })
    hl.bind("CTRL + ALT + SHIFT + " .. key, function()
        hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i), follow = false }))
    end, { description = "Window: Send to workspace " .. i })
end

-- ===== Command+1..9: switch browser tabs only =====
-- keyd forwards Command+1..9 as Super+1..9. Hyprland only sends Ctrl+1..9 to
-- browser windows and does nothing everywhere else (no workspace switching).
local function isBrowserClass(cls)
    local c = string.lower(cls or "")
    local browser_patterns = {
        "firefox", "brave", "chrome", "chromium", "zen", "librewolf", "edge",
        "opera", "vivaldi", "waterfox", "floorp", "tor-browser", "mullvad",
        "falkon", "epiphany", "webkit", "palemoon", "basilisk", "seamonkey",
        "ungoogled", "browser"
    }
    for _, p in ipairs(browser_patterns) do
        if string.find(c, p, 1, true) then return true end
    end
    return false
end

-- Remove ALL desktop digit bindings, including the base config's raw keycode
-- (number row + keypad) workspace binds. Command+1..9 is mapped by keyd
-- directly to Ctrl+1..9, which browsers use for tab switching and the desktop
-- ignores. Workspaces are switched via trackpad swipe (and Ctrl+Alt+digits).
hl.unbind("SUPER + 0")
for _, code in ipairs({ 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
                        87, 88, 89, 83, 84, 85, 79, 80, 81, 90 }) do
    hl.unbind("SUPER + code:" .. code)
end
for i = 1, 9 do
    hl.unbind("SUPER + " .. i)
end

-- Session menu (Lock / Sleep / Power Off / Reboot ...). BackSpace is what the
-- MacBook's Delete key sends, so expose the same menu on Ctrl+Alt+BackSpace too.
hl.bind("CTRL + ALT + BackSpace", hl.dsp.global("quickshell:sessionToggle"), { description = "Shell: Toggle session menu (Mac Delete)" })

-- Command+Shift+4 (keyd forwards it as Ctrl+Shift+4) -> II region snip.
-- Crosshair pointer, drag to select; saves to ~/Pictures/Screenshots and copies.
hl.bind("CTRL + SHIFT + 4", hl.dsp.global("quickshell:regionScreenshot"), { description = "Utilities: Screenshot region >> Pictures/Screenshots" })
hl.bind("SUPER + SHIFT + 4", hl.dsp.global("quickshell:regionScreenshot"), { description = "Utilities: Screenshot region >> Pictures/Screenshots" })

-- ===== Siri-style cyan screen rim =====
-- keyd's overloaded Command key taps out F20; two taps within 420 ms (counted
-- in SiriGlow.qml) light up the cyan glow around every screen edge.
hl.bind("code:198", hl.dsp.exec_cmd("$HOME/Coding/Astra/bin/astra-tap"), { description = "Astra: wake by double-tap Command" })

-- ===== Roamies (KenKaiii/Roamies) shortcuts =====
hl.bind("CTRL + ALT + P", hl.dsp.exec_cmd("$HOME/Coding/Astra/bin/roamies --panel"), { description = "Roamies: Open panel" })
hl.bind("CTRL + ALT + S", hl.dsp.exec_cmd("$HOME/Coding/Astra/bin/roamies --summon"), { description = "Roamies: Show/hide companion" })
hl.bind("CTRL + ALT + A", hl.dsp.exec_cmd("$HOME/Coding/Astra/bin/roamies --ask"), { description = "Roamies: Ask" })
hl.bind("CTRL + ALT + T", hl.dsp.exec_cmd("$HOME/Coding/Astra/bin/roamies --talk"), { description = "Roamies: Talk" })
hl.bind("CTRL + ALT + L", hl.dsp.exec_cmd("$HOME/Coding/Astra/bin/roamies --list"), { description = "Roamies: Show list" })
