-- MacBook Air 13.6" Apple panel: native 2560x1664 at 200% (1280x832 logical).
-- Uses the Serpantinum-proven hl.monitor form because the dotfiles'
-- hl.config({monitor=...}) table form did not apply on Hyprland 0.56.
hl.monitor({
    output = "eDP-1",
    mode = "2560x1664@60",
    position = "0x0",
    scale = 1.6,
})
