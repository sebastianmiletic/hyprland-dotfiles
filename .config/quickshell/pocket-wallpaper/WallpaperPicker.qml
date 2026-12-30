// WallpaperPicker.qml — ilyamiro coverflow (parallelogram / skew cards)
// over an IMMERSIVE BACKGROUND: the selected wallpaper, blurred and darkened,
// fills the screen and crossfades as you navigate. That way the picker does not
// fight with whatever desktop/terminal is behind it and the cards stand out
// cleanly.
//
// Maximum-smoothness engine: each SLOT has a FIXED WIDTH (zero relayout when
// scrolling) and the card, of FIXED SIZE, is only animated with
// `scale`+`opacity` (a continuous function of its distance to the centre). No
// Behaviors that drift out of sync, no re-decoding and NO shadow layers per
// card (that killed performance). The inner image has a fixed size and always
// covers the parallelogram -> never any clipped corners.
//
// The cards do NOT read the original wallpapers but the 500 px thumbnails that
// scripts/wall-thumbs.sh keeps in ~/.cache/wallpaper-thumbs: decoding the
// originals (up to 6 MB) to paint a small card cost ~12x more.
// Each thumbnail keeps the full name of the original plus ".jpg", so the real
// path is recovered by dropping that suffix (see originalOf).
//
// Contract kept: GlobalShortcut "wallpaper" and the set-wallpaper.sh script.
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import Qt.labs.folderlistmodel

Scope {
    id: root
    property bool open: Quickshell.env("WALLPAPER_PICKER_OPEN") === "1"
    readonly property string home: Quickshell.env("HOME")
    readonly property string wallsDir:  home + "/Pictures/wallpapers"
    readonly property string thumbsDir: home + "/.cache/wallpaper-thumbs"

    // "anime-9o9yw1.jpg.jpg" -> "~/Pictures/wallpapers/anime-9o9yw1.jpg"
    function originalOf(thumbName) { return root.wallsDir + "/" + String(thumbName).replace(/\.jpg$/, "") }
    function apply(thumbName) {
        root.currentThumb = thumbName
        Quickshell.execDetached([root.home + "/.config/quickshell/pocket-wallpaper/apply-wallpaper.sh", root.originalOf(thumbName)])
        root.open = false
    }

    // ----- center the carousel on the wallpaper that is currently applied -----
    property string currentThumb: ""
    property bool needCenter: false

    function thumbIndexOf(name) {
        if (!name) return -1
        for (var i = 0; i < wallModel.count; i++) {
            if (wallModel.get(i, "fileName") === name) return i
        }
        return -1
    }

    function centerOnCurrent() {
        if (wallModel.count <= 0) return
        var idx = root.thumbIndexOf(root.currentThumb)
        if (idx < 0) idx = Math.floor((wallModel.count - 1) / 2)
        var oldDuration = carousel.highlightMoveDuration
        carousel.animateChanges = false
        carousel.highlightMoveDuration = 0
        carousel.currentIndex = idx
        carousel.positionViewAtIndex(idx, ListView.Center)
        carousel.highlightMoveDuration = oldDuration
        root.needCenter = false
        animationUnlock.restart()
    }

    Timer {
        id: animationUnlock
        interval: 140
        repeat: false
        onTriggered: carousel.animateChanges = true
    }

    function requestCenter() {
        root.needCenter = true
        currentWallProc.running = false
        currentWallProc.running = true
        if (wallModel.count > 0) Qt.callLater(root.centerOnCurrent)
    }

    Process {
        id: currentWallProc
        running: true
        command: ["bash", "-c", "jq -r '.background.wallpaperPath // empty' \"$HOME/.config/illogical-impulse/config.json\" 2>/dev/null | xargs -r basename | sed 's/$/.jpg/'"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.currentThumb = text.trim()
                if (root.open) Qt.callLater(root.centerOnCurrent)
            }
        }
    }

    // Refreshes the thumbnail cache: when the shell starts and every time the
    // picker opens. Warm it takes ~30 ms (it only checks dates).
    Process {
        id: thumbsProc
        command: ["bash", root.home + "/.config/quickshell/pocket-wallpaper/scripts/wall-thumbs.sh"]
        onExited: {
            // If the cache did not exist yet, the model's watcher never sees it
            // being born and it has to be re-pointed by hand once.
            if (wallModel.count === 0) { wallModel.folder = ""; wallModel.folder = "file://" + root.thumbsDir }
        }
    }
    function refreshThumbs() { thumbsProc.running = false; thumbsProc.running = true }

    function warmTransitions() { /* contagion transitions need no model pre-cut */ }
    Component.onCompleted: {
        root.refreshThumbs()
        if (root.open) {
            Qt.callLater(() => stage.forceActiveFocus())
            root.requestCenter()
        }
    }

    GlobalShortcut { name: "wallpaper"; description: "Wallpaper picker"; onPressed: root.open = !root.open }

    IpcHandler {
        target: "pocketWallpaper"

        function toggle(): string {
            root.open = !root.open
            return root.open ? "open" : "closed"
        }
        function openPicker(): string {
            root.open = true
            return "open"
        }
        function close(): string {
            root.open = false
            return "closed"
        }
        function state(): string {
            return root.open ? "open" : "closed"
        }
    }
    // HyprlandFocusGrab omitted in standalone picker: its initial onCleared fired
    // right after startup and closed the picker. PanelWindow keyboardFocus handles keys.

    FolderListModel {
        id: wallModel
        folder: "file://" + root.thumbsDir
        nameFilters: ["*.jpg"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    PanelWindow {
        id: win
        // Only on the screen you are looking at, not always on the first one.
        screen: ShellState.focusedScreen
        // Mapped until the fade-out finishes: with visible bound only to open,
        // the window was unmapped in the same frame and the closing animation
        // was never seen (the no_anim in hyprland.lua relies on this stage
        // fading out by itself).
        visible: root.open || stage.opacity > 0.001
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        // Exclusive only while it is open: during the ~110 ms of the fade-out
        // the window is still mapped and must not hold on to anything.
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        // Without a namespace no layerrule is possible: it is the handle by which
        // Hyprland animates THIS surface and not all of them alike.
        WlrLayershell.namespace: "quickshell:wallpaper"

        Item {
            id: stage
            anchors.fill: parent
            focus: true
            opacity: root.open ? 1 : 0
            scale: root.open ? 1 : 0.965
            transformOrigin: Item.Center

            // Smooth, clean glass-like enter/exit: fade + subtle settle.
            Behavior on opacity {
                NumberAnimation {
                    duration: root.open ? 260 : 150
                    easing.type: root.open ? Easing.OutCubic : Easing.InCubic
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: root.open ? 300 : 170
                    easing.type: root.open ? Easing.OutCubic : Easing.InCubic
                }
            }

            Connections {
                target: root
                function onOpenChanged() {
                    if (!root.open) return
                    stage.forceActiveFocus()
                    root.refreshThumbs()
                    root.warmTransitions()
                    // Center immediately using the current wallpaper already
                    // known at startup, then refresh asynchronously.
                    root.centerOnCurrent()
                    root.requestCenter()
                }
            }

            Connections {
                target: wallModel
                function onCountChanged() {
                    if (root.open && root.needCenter) Qt.callLater(root.centerOnCurrent)
                }
            }

            Keys.onEscapePressed: root.open = false
            Keys.onLeftPressed:   carousel.decrementCurrentIndex()
            Keys.onRightPressed:  carousel.incrementCurrentIndex()
            Keys.onReturnPressed: carousel.applyCurrent()
            Keys.onEnterPressed:  carousel.applyCurrent()
            WheelHandler {
                onWheel: (e) => {
                    if (e.angleDelta.y > 0 || e.angleDelta.x > 0) carousel.decrementCurrentIndex()
                    else carousel.incrementCurrentIndex()
                }
            }

            // NO BACKGROUND: the picker floats transparent over the desktop (no
            // blurred wallpaper and no veil). The cards are opaque and the chrome
            // carries a shadow halo so it reads over any background.
            // A click on an empty area closes it.
            MouseArea { anchors.fill: parent; z: -1; onClicked: root.open = false }

            // ----- Classic coverflow (parallelogram / skew cards) -----
            // All cards keep the same proportions; the centred card is full
            // size and each step away scales down gently and evenly.
            ListView {
                id: carousel
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; verticalCenterOffset: 6 }
                height: 500
                orientation: ListView.Horizontal
                model: wallModel
                property real iw: 500                            // hero base width
                property real ih: 380                            // hero height
                property real skew: -0.35
                property real bw: 2
                property real heroSlotW: iw + 6
                property real neighborScale: 0.94                // edges just a touch smaller
                property real scaleDecay: 0.90                   // each step further a bit smaller
                property real peekFraction: 1.0 / 3.0            // only ~1/3 of next cards visible
                property bool animateChanges: false

                function sideCardWidth(step) {
                    return iw * neighborScale * Math.pow(scaleDecay, Math.max(0, step - 1))
                }
                // How far a side card must slide toward the centre, behind the
                // nearer cards, so each successive card peeks out by ~1/3 width.
                function tuckFor(dist, cardWidth) {
                    if (dist <= 0) return 0
                    var outer = iw / 2.0
                    for (var k = 1; k <= dist; k++) {
                        outer += sideCardWidth(k) * peekFraction
                    }
                    var desiredCenter = outer - cardWidth / 2.0
                    var slotCenter = heroSlotW / 2.0
                    for (var j = 1; j < dist; j++) {
                        slotCenter += sideCardWidth(j) + 4
                    }
                    slotCenter += (cardWidth + 4) / 2.0
                    return slotCenter - desiredCenter
                }
                spacing: 0; clip: false; cacheBuffer: 4000
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: (width - heroSlotW) / 2
                preferredHighlightEnd:   (width + heroSlotW) / 2
                highlightMoveDuration: 340
                highlightMoveVelocity: 3200
                snapMode: ListView.SnapToItem
                boundsBehavior: Flickable.StopAtBounds
                maximumFlickVelocity: 6000

                header: Item { width: Math.max(0, (carousel.width - carousel.heroSlotW) / 2) }
                footer: Item { width: Math.max(0, (carousel.width - carousel.heroSlotW) / 2) }

                function applyCurrent() {
                    if (currentIndex < 0 || wallModel.count <= currentIndex) return
                    root.apply(wallModel.get(currentIndex, "fileName"))
                }

                delegate: Item {
                    id: slot
                    readonly property int dist: Math.abs(index - carousel.currentIndex)
                    readonly property bool isCurrent: index === carousel.currentIndex
                    readonly property real scaleFactor: isCurrent ? 1.0
                        : carousel.neighborScale * Math.pow(carousel.scaleDecay, Math.max(0, dist - 1))
                    readonly property real cardW: carousel.iw * scaleFactor
                    readonly property real cardH: carousel.ih * scaleFactor
                    readonly property real tuck: carousel.tuckFor(dist, cardW)
                    width: cardW + (isCurrent ? 6 : 4)
                    height: carousel.height
                    z: Math.round(100 - dist * 2)
                    opacity: dist <= 5 ? 1 : Math.max(0.12, 1 - (dist - 5) * 0.18)

                    Behavior on width {
                        enabled: carousel.animateChanges
                        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                    }

                    Item {
                        id: card
                        width: slot.cardW
                        height: slot.cardH
                        x: (parent.width - width) / 2 + (slot.isCurrent ? 0 : (index > carousel.currentIndex ? -slot.tuck : slot.tuck))
                        y: (parent.height - height) / 2
                        readonly property real cornerRadius: height * 0.058

                        Behavior on x {
                            enabled: carousel.animateChanges
                            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                        }
                        Behavior on width {
                            enabled: carousel.animateChanges
                            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                        }
                        Behavior on height {
                            enabled: carousel.animateChanges
                            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                        }

                        // Shear relative to the vertical CENTRE -> it centres itself.
                        transform: Matrix4x4 {
                            matrix: Qt.matrix4x4(1, carousel.skew, 0, -carousel.skew * card.height / 2,
                                                 0, 1, 0, 0,
                                                 0, 0, 1, 0,
                                                 0, 0, 0, 1)
                        }

                        // Rounded frame: dark base + subtle edge.
                        Rectangle {
                            anchors.fill: parent
                            color: Colors.bg
                            border.width: 1
                            border.color: Colors.hairline
                            radius: card.cornerRadius
                        }
                        // Straight content (inverse shear) with a rounded mask.
                        Item {
                            id: imageFrame
                            anchors.fill: parent
                            anchors.margins: carousel.bw
                            clip: true
                            layer.enabled: true
                            layer.effect: OpacityMask {
                                maskSource: Rectangle {
                                    width: imageFrame.width
                                    height: imageFrame.height
                                    radius: Math.max(0, card.cornerRadius - carousel.bw)
                                }
                            }
                            Image {
                                anchors.centerIn: parent
                                width: card.width + card.height * Math.abs(carousel.skew) + 12
                                height: card.height
                                fillMode: Image.PreserveAspectCrop
                                source: model.fileUrl
                                asynchronous: true; cache: true; mipmap: true
                                sourceSize: Qt.size(Math.ceil(carousel.iw + carousel.ih * Math.abs(carousel.skew) + 12), Math.ceil(carousel.ih))
                                transform: Matrix4x4 {
                                    matrix: Qt.matrix4x4(1, -carousel.skew, 0, carousel.skew * card.height / 2,
                                                         0, 1, 0, 0,
                                                         0, 0, 1, 0,
                                                         0, 0, 0, 1)
                                }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: slot.isCurrent ? carousel.applyCurrent() : (carousel.currentIndex = index)
                        }
                    }
                }
            }

            // Empty state.
            StyledText {
                anchors.centerIn: parent
                visible: wallModel.count === 0
                text: I18n.tr("No hay wallpapers en {0}", "~/Pictures/wallpapers")
                color: Colors.label
                font.pixelSize: Appearance.fsL
                opacity: 0.85
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: "#000000"
                    shadowBlur: 1.0
                    blurMax: 16
                    shadowVerticalOffset: 0
                }
            }
        }
    }
}
