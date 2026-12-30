-- Custom window rules to override base rules
-- Terminals stay transparent, but skip compositor blur/shadows so typing and
-- scrolling do not trigger expensive full-window blur redraws.
hl.window_rule({
    match = {class = "kitty"},
    no_blur = false,
    no_shadow = true,
    border_size = 0
})

-- Brave: clearly visible glass effect while keeping fullscreen media opaque.
hl.window_rule({
    match = {class = "brave-browser"},
    opacity = "0.86 override 0.80 override 1.0 override",
    no_blur = false,
    no_shadow = true,
    border_size = 0
})

-- OpenCloud behaves like a normal maximized app: it fills the usable workspace
-- while keeping the desktop bar visible.
hl.window_rule({
    match = {class = "^opencloud$"},
    maximize = true,
    border_size = 0
})

-- TradingView fills the usable workspace without changing its Wayland buffer scale.
hl.window_rule({
    match = {class = "^(TradingView|tradingview)$"},
    maximize = true,
    border_size = 0
})

-- Other terminals use the same low-overhead policy.
hl.window_rule({
    match = {class = "^(foot|alacritty|wezterm|ghostty)$"},
    no_blur = false,
    no_shadow = true,
    border_size = 0
})

-- Glass surfaces use the exact same transparent + blur treatment as the bar.
hl.layer_rule({ match = { namespace = "quickshell:bar" }, blur = true, xray = true, ignore_alpha = 0.0 })
hl.layer_rule({ match = { namespace = "quickshell:(popup|sidebarLeft|sidebarRight|overview|workspaceOverview|notificationPopup)" }, blur = true, xray = true, ignore_alpha = 0.0 })
-- Frosted backdrop behind password dialogs (only alive while a prompt is open).
hl.layer_rule({ match = { namespace = "quickshell:polkit" }, blur = true, xray = true, ignore_alpha = 0.0 })

-- Firefox: keep translucent chrome but skip compositor blur. Blurring the
-- whole browser window every frame caused video jitter on Asahi; the browser's
-- own dark glass CSS still supplies the look.
hl.window_rule({
    match = {class = "^(org[.]mozilla[.]firefox|firefox|firefox-esr|Firefox)$"},
    opacity = "0.93 override 0.88 override 0.97 override",
    no_blur = true,
    no_shadow = true,
    border_size = 0
})

-- File managers: floating centered windows (geometry restored by Lua helper).
hl.window_rule({
    match = {class = "^org[.]gnome[.]Nautilus$"},
    float = true,
    no_blur = false,
    no_shadow = true,
    border_size = 0
})
hl.window_rule({
    match = {class = "^com[.]sebastian[.]Finder$"},
    float = true,
    no_blur = false,
    no_shadow = true,
    border_size = 0
})

-- Bambu Studio: no border and no top bar (GTK_CSD=0 set through Flatpak override).
hl.window_rule({
    match = {class = "^(BambuStudio|bambu-studio|com[.]bambulab[.]BambuStudio)$"},
    border_size = 0,
    no_blur = true,
    no_shadow = true
})

-- Astra control center: floating settings window.
hl.window_rule({
    match = {class = "^ai[.]astra[.]Control$"},
    float = true,
    center = true,
    no_blur = false,
    no_shadow = false
})

-- Fullscreen Firefox video: don't blur/translucent-composite every frame.
hl.window_rule({
    match = {class = "^(org[.]mozilla[.]firefox|firefox|firefox-esr|Firefox)$", fullscreen = true},
    opacity = "1.0 override 1.0 override 1.0 override",
    no_blur = true,
    no_shadow = true,
    border_size = 0
})
