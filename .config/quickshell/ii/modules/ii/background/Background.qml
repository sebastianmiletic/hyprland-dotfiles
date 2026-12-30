// Lightweight wallpaper background for the notch MacBook setup.
// The pocket-dots pixel-contagion overlay (WallpaperFx.qml) handles the
// wallpaper transition, so this layer only needs one cropped image.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common

Variants {
    id: root
    model: Quickshell.screens

    PanelWindow {
        id: bgRoot
        required property var modelData

        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        property list<HyprlandWorkspace> workspacesForMonitor: Hyprland.workspaces.values.filter(workspace => workspace.monitor && workspace.monitor.name == monitor.name)
        property var activeWorkspaceWithFullscreen: workspacesForMonitor.filter(workspace => ((workspace.toplevels.values.filter(window => window.wayland?.fullscreen)[0] != undefined) && workspace.active))[0]
        visible: GlobalStates.screenLocked || (!(activeWorkspaceWithFullscreen != undefined)) || !Config?.options.background.hideWhenFullscreen

        readonly property bool wallpaperIsVideo: {
            const p = String(Config.options.background.wallpaperPath || "").toLowerCase()
            return p.endsWith(".mp4") || p.endsWith(".webm") || p.endsWith(".mkv") || p.endsWith(".avi") || p.endsWith(".mov")
        }
        readonly property string wallpaperPath: wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath

        screen: modelData
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: GlobalStates.screenLocked ? WlrLayer.Overlay : WlrLayer.Bottom
        WlrLayershell.namespace: "quickshell:background"
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        // Animated wallpapers are painted by mpvpaper on the background layer;
        // keep this layer out of the way instead of covering the video with its
        // still thumbnail.
        color: bgRoot.wallpaperIsVideo ? "transparent" : "black"

        Image {
            id: wallpaper
            visible: !bgRoot.wallpaperIsVideo
            anchors.fill: parent
            source: bgRoot.wallpaperPath ? ("file://" + bgRoot.wallpaperPath) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            mipmap: true
        }
    }
}
