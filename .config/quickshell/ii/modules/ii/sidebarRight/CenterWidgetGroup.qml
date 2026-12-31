import qs.modules.common
import qs.modules.ii.sidebarRight.notifications
import QtQuick

Rectangle {
    radius: Appearance.rounding.normal
    color: Appearance.colors.colGlassPanel
    clip: true

    NotificationList {
        anchors.fill: parent
        anchors.margins: 14
    }
}
