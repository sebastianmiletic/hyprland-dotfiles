pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.panels.lock
import QtQuick
import Quickshell

LockScreen {
    id: root

    // The lock surface is opaque (dimmed wallpaper + UI) so the desktop stays
    // exactly where it was underneath. No workspace switching is needed; lock
    // and unlock are clean fades handled by LockSurface.
    lockSurface: LockSurface {
        context: root.context
    }
}
