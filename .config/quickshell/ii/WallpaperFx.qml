// WallpaperFx.qml — wallpaper transitions adapted from diegoMalagrida/pocket-dots
// (WallpaperFx.qml + shaders/wallfx.frag + ~/.local/bin/wallfx) for the
// illogical-impulse Quickshell shell.
//
// The overlay sits in the Bottom layer: above the shell's own wallpaper layer
// and below application windows. It shows the OLD wallpaper first, runs the
// pocket-dots pixel-contagion shader to the NEW wallpaper, then fades out to
// reveal the new wallpaper that switchwall.sh already applied underneath.
// No awww dependency: the shell itself is the wallpaper daemon here.
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick

Scope {
    id: root

    property int msContagio: 1800
    property int msFade: 140
    property real glow: 0.9
    property real inkStrength: 1.0

    property string oldPath: ""
    property string newPath: ""
    property string kind: "contagio"
    property string fieldPath: ""
    property string linePath: ""
    property string phase: "idle"   // idle -> loading -> run -> fadeout -> idle
    property real t: 0
    property real fade: 0
    property int gen: 0
    property int readyCount: 0

    // Monochrome black / white / grey transition palette.
    property color ember: "#e6e6e6"
    property color ink: "#ffffff"
    property real seed: 0

    readonly property int screenCount: screens.instances.length
    readonly property bool active: phase !== "idle"

    function prepare(o, n, k, f, l) {
        if (root.active) root.finish()
        root.oldPath = o
        root.newPath = n
        root.kind = k === "perfil" ? "perfil" : "contagio"
        root.fieldPath = f
        root.linePath = l || f
        root.t = 0
        root.fade = 0
        root.readyCount = 0
        root.gen++
        root.phase = "loading"
        watchdog.restart()
    }

    function screenReady() {
        if (root.phase !== "loading") return
        root.readyCount++
        if (root.readyCount < root.screenCount) return
        watchdog.stop()
        root.phase = "ready"
        root.go()
    }

    function go() {
        if (root.phase !== "ready" && root.phase !== "loading") return
        root.seed = Math.random() * 100
        root.fade = 1
        root.t = 0
        root.phase = "run"
        run.restart()
    }

    function maybeFinish() {
        if (run.running) return
        root.phase = "fadeout"
        fadeOut.restart()
    }

    function finish() {
        run.stop()
        fadeOut.stop()
        watchdog.stop()
        root.phase = "idle"
        root.fade = 0
        root.t = 0
        root.oldPath = ""
        root.newPath = ""
        root.fieldPath = ""
        root.linePath = ""
    }

    NumberAnimation {
        id: run
        target: root
        property: "t"
        from: 0
        to: 1
        duration: root.msContagio
        easing.type: Easing.Linear
        onFinished: root.maybeFinish()
    }

    NumberAnimation {
        id: fadeOut
        target: root
        property: "fade"
        from: 1
        to: 0
        duration: root.msFade
        easing.type: Easing.OutQuad
        onFinished: root.finish()
    }

    Timer {
        id: watchdog
        interval: 2500
        onTriggered: root.finish()
    }

    IpcHandler {
        target: "wallfx"

        function play(oldImg: string, newImg: string, kind: string, field: string, line: string): string {
            root.prepare(oldImg, newImg, kind, field, line)
            return "ok"
        }

        function state(): string {
            return root.phase
        }

        function stop(): string {
            root.finish()
            return "ok"
        }

        function tune(key: string, value: string): string {
            root[key] = Number(value)
            return key + "=" + root[key]
        }
    }

    Variants {
        id: screens
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: root.active
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "quickshell:wallfx"

            readonly property bool loaded: oldImg.status === Image.Ready
                && newImg.status === Image.Ready
                && fieldImg.status === Image.Ready
                && lineImg.status === Image.Ready
            onLoadedChanged: if (loaded) root.screenReady()

            Image {
                id: oldImg
                visible: false
                asynchronous: true
                cache: false
                source: root.oldPath ? "file://" + root.oldPath : ""
                sourceSize: Qt.size(win.width, win.height)
                fillMode: Image.PreserveAspectCrop
            }
            Image {
                id: newImg
                visible: false
                asynchronous: true
                cache: false
                source: root.newPath ? "file://" + root.newPath : ""
                sourceSize: Qt.size(win.width, win.height)
                fillMode: Image.PreserveAspectCrop
            }
            Image {
                id: fieldImg
                visible: false
                asynchronous: true
                cache: false
                smooth: root.kind === "perfil"
                source: root.fieldPath ? "file://" + root.fieldPath : ""
            }
            Image {
                id: lineImg
                visible: false
                asynchronous: true
                cache: false
                source: root.linePath ? "file://" + root.linePath : ""
            }

            function crop(img) {
                const iw = Math.max(img.implicitWidth, 1)
                const ih = Math.max(img.implicitHeight, 1)
                const s = Math.max(win.width / iw, win.height / ih)
                const w = win.width / (iw * s)
                const h = win.height / (ih * s)
                return Qt.vector4d((1 - w) / 2, (1 - h) / 2, w, h)
            }

            ShaderEffect {
                anchors.fill: parent
                visible: win.loaded
                opacity: root.fade
                property var oldTex: oldImg
                property var newTex: newImg
                property var fieldTex: fieldImg
                property var lineTex: lineImg
                property real t: root.t
                property real mode: root.kind === "perfil" ? 1 : 0
                property real sw: win.width
                property real sh: win.height
                property real fw: Math.max(fieldImg.implicitWidth, 1)
                property real fh: Math.max(fieldImg.implicitHeight, 1)
                property real lw: Math.max(lineImg.implicitWidth, 1)
                property real lh: Math.max(lineImg.implicitHeight, 1)
                property real glow: root.glow
                property real lineW: 1.5
                property real sdRange: 16
                property real seed: root.seed
                property vector4d cropOld: win.crop(oldImg)
                property vector4d cropNew: win.crop(newImg)
                property color ember: root.ember
                property color ink: root.ink
                fragmentShader: Qt.resolvedUrl("shaders/wallfx.v15.frag.qsb")
            }
        }
    }
}
