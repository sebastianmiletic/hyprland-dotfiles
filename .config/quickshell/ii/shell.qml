//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

// Remove two slashes below and adjust the value to change the UI scale
////@ pragma Env QT_SCALE_FACTOR=1

import "modules/common"
import "services"
import "panelFamilies"
import qs.modules.ii.siriGlow

import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root

    // Stuff for every panel family
    ReloadPopup {}

    // Two-finger corner swipes open and dismiss the sidebars.
    Process {
        command: ["/usr/bin/python3", "-u", Quickshell.shellPath("scripts/sidebar-swipes.py")]
        running: !GlobalStates.screenLocked
        stdout: SplitParser {
            onRead: data => {
                if (GlobalStates.screenLocked) return;
                if (data === "close-right" || (data === "left" && GlobalStates.sidebarRightOpen))
                    GlobalStates.sidebarRightOpen = false;
                else if (data === "close-left" || (data === "right" && GlobalStates.sidebarLeftOpen))
                    GlobalStates.sidebarLeftOpen = false;
                else if (data === "left")
                    GlobalStates.sidebarLeftOpen = true;
                else if (data === "right")
                    GlobalStates.sidebarRightOpen = true;
            }
        }
    }

    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme()
        Hyprsunset.load()
        FirstRunExperience.load()
        ConflictKiller.load()
        Cliphist.refresh()
        Wallpapers.load()
        Updates.load()
    }


    // Panel families
    property list<string> families: ["ii", "waffle"]
    function cyclePanelFamily() {
        const currentIndex = families.indexOf(Config.options.panelFamily)
        const nextIndex = (currentIndex + 1) % families.length
        Config.options.panelFamily = families[nextIndex]
    }

    component PanelFamilyLoader: LazyLoader {
        required property string identifier
        property bool extraCondition: true
        active: Config.ready && Config.options.panelFamily === identifier && extraCondition
    }
    
    PanelFamilyLoader {
        identifier: "ii"
        component: IllogicalImpulseFamily {}
    }

    PanelFamilyLoader {
        identifier: "waffle"
        component: WaffleFamily {}
    }


    // Shortcuts
    IpcHandler {
        target: "panelFamily"

        function cycle(): void {
            root.cyclePanelFamily()
        }
    }

    GlobalShortcut {
        name: "panelFamilyCycle"
        description: "Cycles panel family"

        onPressed: root.cyclePanelFamily()
    }

    // Pocket-dots wallpaper transition overlay (pixel contagion / outline).
    WallpaperFx {}

    // Siri-style cyan screen-edge illumination (double-tap Command).
    SiriGlow {}

    // Notification access for Astra (read/clear).
    IpcHandler {
        target: "notifs"
        function clear(): void { Notifications.discardAllNotifications() }
        function count(): string { return String(Notifications.list.length) }
        function list(): string { return Notifications.stringifyList(Notifications.list) }
    }
}

