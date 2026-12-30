pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    required property Component lockSurface
    property alias context: lockContext
    property Component sessionLockSurface: WlSessionLockSurface {
        id: sessionLockSurface
        // Keep the surface transparent: with misc:session_lock_xray enabled in
        // Hyprland, the live desktop shows underneath and LockSurface itself does
        // the single clean cross-fade (desktop <-> lock screen).
        color: "transparent"
        Loader {
            // The lock surface component only exists while the session is locked,
            // so no Loader fade/recreation is needed here.
            active: true
            anchors.fill: parent
            sourceComponent: root.lockSurface
        }
    }

    Process {
        id: unlockKeyringProc
        onExited: (exitCode, exitStatus) => {
            KeyringStorage.fetchKeyringData();
        }
    }
    function unlockKeyring() {
        unlockKeyringProc.exec({
            environment: ({
                "UNLOCK_PASSWORD": lockContext.currentText
            }),
            command: ["bash", "-c", Quickshell.shellPath("scripts/keyring/unlock.sh")]
        })
    }

    // This stores all the information shared between the lock surfaces on each screen.
    // https://github.com/quickshell-mirror/quickshell-examples/tree/master/lockscreen
    LockContext {
        id: lockContext

        Connections {
            target: GlobalStates
            function onScreenLockedChanged() {
                if (GlobalStates.screenLocked) {
                    lockContext.reset();
                    lockContext.tryFingerUnlock();
                }
            }
        }

        onUnlocked: (targetAction) => {
            if (lockContext.unlocking) return;
            root.pendingUnlockAction = targetAction;
            lockContext.unlocking = true;
            unlockTimer.restart();
        }
    }

    property int pendingUnlockAction: LockContext.ActionEnum.Unlock

    Timer {
        id: unlockTimer
        // Match LockSurface's 160 ms fade-out (1 frame margin) so the surface
        // is released only after it has faded to fully transparent.
        interval: 170
        repeat: false
        onTriggered: root.finishUnlock()
    }

    function finishUnlock() {
        var targetAction = root.pendingUnlockAction;
        root.pendingUnlockAction = LockContext.ActionEnum.Unlock;

        if (targetAction == LockContext.ActionEnum.Poweroff) {
            Session.poweroff();
            return;
        } else if (targetAction == LockContext.ActionEnum.Reboot) {
            Session.reboot();
            return;
        }

        // Unlock the keyring if configured to do so
        if (Config.options.lock.security.unlockKeyring) root.unlockKeyring(); // Async

        // Unlock the screen after the clean fade-out.
        GlobalStates.screenLocked = false;

        // Reset
        lockContext.reset();

        // Post-unlock actions
        if (lockContext.alsoInhibitIdle) {
            lockContext.alsoInhibitIdle = false;
            Idle.toggleInhibit(true);
        }
    }

    WlSessionLock {
        id: lock
        locked: GlobalStates.screenLocked
        surface: root.sessionLockSurface
    }

    function lock() {
        if (Config.options.lock.useHyprlock) {
            Quickshell.execDetached(["bash", "-c", "pidof hyprlock || hyprlock"]);
            return;
        }
        GlobalStates.screenLocked = true;
    }

    IpcHandler {
        target: "lock"

        function activate(): void {
            root.lock();
        }
        function focus(): void {
            lockContext.shouldReFocus();
        }
    }

    GlobalShortcut {
        name: "lock"
        description: "Locks the screen"

        onPressed: {
            root.lock()
        }
    }

    GlobalShortcut {
        name: "lockFocus"
        description: "Re-focuses the lock screen. This is because Hyprland after waking up for whatever reason"
            + "decides to keyboard-unfocus the lock screen"

        onPressed: {
            lockContext.shouldReFocus();
        }
    }

    function initIfReady() {
        if (!Config.ready || !Persistent.ready) return;
        if (Config.options.lock.launchOnStartup && Persistent.isNewHyprlandInstance) {
            root.lock();
        } else {
            KeyringStorage.fetchKeyringData();
        }
    }
    Connections {
        target: Config
        function onReadyChanged() {
            root.initIfReady();
        }
    }
    Connections {
        target: Persistent
        function onReadyChanged() {
            root.initIfReady();
        }
    }
}
