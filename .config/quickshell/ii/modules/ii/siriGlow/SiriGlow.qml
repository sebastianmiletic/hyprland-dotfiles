import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Siri-style luminous rim that hugs the whole screen edge.
// Trigger with: qs -c ii ipc call siriGlow trigger
//        (or)   qs -c ii ipc call siriGlow tap      (twice within doubleTapMs)
// Colour test:  qs -c ii ipc call siriGlow demo
Scope {
    id: root

    property bool active: false
    property real gain: 0.0
    property real clock: 0
    property real lastTap: 0
    property int holdMs: 3600
    property real radius: 14
    property int doubleTapMs: 420
    property int palette: 0
    property real customR: 1.0
    property real customG: 1.0
    property real customB: 1.0

    // Demo / colour test
    property int demoIndex: -1
    property int demoSecs: 5
    readonly property var demoOrder: [1, 2, 0, 3, 4] // Gold, White, Cyan, Rose, Violet
    readonly property var paletteNames: ["Cyan", "Gold", "White", "Rose", "Violet"]

    function notify(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Siri Glow",
            "-h", "string:x-canonical-private-synchronous:siriglow",
            "-t", "1800", title, body])
    }

    function trigger() {
        console.log("SIRIGLOW trigger")
        demoTimer.stop()
        demoOut.stop()
        demoIn.stop()
        fadeOutAnim.stop()
        showAnim.stop()
        hideAnim.stop()
        root.demoIndex = -1
        if (!root.active) {
            root.gain = 0
            root.active = true
        }
        gainAnim.restart()
    }

    function stop() {
        demoTimer.stop()
        demoOut.stop()
        demoIn.stop()
        fadeOutAnim.stop()
        showAnim.stop()
        hideAnim.stop()
        gainAnim.stop()
        root.demoIndex = -1
        root.gain = 0
        root.active = false
    }

    // Persistent state glow for the voice assistant daemon.
    // show(paletteIndex) lights the rim and keeps it on until hide().
    function show(index) {
        gainAnim.stop()
        demoTimer.stop()
        demoOut.stop()
        demoIn.stop()
        fadeOutAnim.stop()
        hideAnim.stop()
        root.demoIndex = -1
        const i = Number(index)
        if (!isNaN(i))
            root.palette = Math.max(0, Math.min(root.paletteNames.length, Math.round(i))) // 0..4 presets, 5 = custom
        if (!root.active) {
            root.gain = 0
            root.active = true
        }
        showAnim.restart()
    }

    function setColor(r, g, b) {
        root.customR = Math.max(0, Math.min(1, Number(r)))
        root.customG = Math.max(0, Math.min(1, Number(g)))
        root.customB = Math.max(0, Math.min(1, Number(b)))
        root.palette = 5
    }

    function showColor(r, g, b) {
        root.setColor(r, g, b)
        root.show(5)
    }

    function hide() {
        gainAnim.stop()
        demoTimer.stop()
        demoOut.stop()
        demoIn.stop()
        fadeOutAnim.stop()
        showAnim.stop()
        root.demoIndex = -1
        if (root.active) hideAnim.restart()
        else root.gain = 0
    }

    function toggle() {
        if (root.active) root.stop()
        else root.trigger()
    }

    function tap() {
        const now = Date.now()
        const dt = now - root.lastTap
        console.log("SIRIGLOW tap dt=" + dt)
        if (dt > 40 && dt <= root.doubleTapMs) {
            root.lastTap = 0
            root.trigger()
        } else {
            root.lastTap = now
        }
    }

    function startDemo() {
        gainAnim.stop()
        fadeOutAnim.stop()
        demoOut.stop()
        showAnim.stop()
        hideAnim.stop()
        if (!root.active) root.gain = 0
        root.active = true
        root.demoIndex = 0
        root.palette = root.demoOrder[0]
        demoIn.restart()
        notify("Colour test — " + root.paletteNames[root.palette],
               "1 / " + root.demoOrder.length + " · " + root.demoSecs + " s each")
        demoTimer.interval = root.demoSecs * 1000
        demoTimer.restart()
    }

    function setPalette(index) {
        const i = Number(index)
        if (i >= 0 && i < root.paletteNames.length) {
            root.palette = i
            console.log("SIRIGLOW palette=" + root.paletteNames[i])
        }
    }

    SequentialAnimation {
        id: gainAnim
        NumberAnimation { target: root; property: "gain"; to: 1.15; duration: 170; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "gain"; to: 1.0; duration: 420; easing.type: Easing.InOutSine }
        PauseAnimation { duration: root.holdMs }
        NumberAnimation { target: root; property: "gain"; to: 0.0; duration: 700; easing.type: Easing.InCubic }
        ScriptAction { script: root.active = false }
    }

    NumberAnimation { id: demoIn; target: root; property: "gain"; to: 1.0; duration: 240; easing.type: Easing.OutCubic }
    NumberAnimation { id: demoOut; target: root; property: "gain"; to: 0.0; duration: 650; easing.type: Easing.InCubic; onFinished: root.active = false }
    NumberAnimation { id: fadeOutAnim; target: root; property: "gain"; to: 0.0; duration: 650; easing.type: Easing.InCubic; onFinished: root.active = false }
    NumberAnimation { id: showAnim; target: root; property: "gain"; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
    NumberAnimation { id: hideAnim; target: root; property: "gain"; to: 0.0; duration: 480; easing.type: Easing.InCubic; onFinished: root.active = false }

    Timer {
        id: demoTimer
        repeat: true
        onTriggered: {
            root.demoIndex++
            if (root.demoIndex >= root.demoOrder.length) {
                demoTimer.stop()
                root.demoIndex = -1
                demoOut.restart()
                return
            }
            root.palette = root.demoOrder[root.demoIndex]
            root.notify("Colour test — " + root.paletteNames[root.palette],
                        (root.demoIndex + 1) + " / " + root.demoOrder.length)
        }
    }

    NumberAnimation on clock {
        running: root.active
        loops: Animation.Infinite
        from: 0
        to: 3600
        duration: 3600000
        easing.type: Easing.Linear
    }

    Variants {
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
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell:siriGlow"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            ShaderEffect {
                anchors.fill: parent
                property real t: root.clock
                property real sw: win.width
                property real sh: win.height
                property real radius: root.radius * Math.min(win.width / 1600, win.height / 1040)
                property real gain: root.gain
                property real palette: root.palette
                property real customR: root.customR
                property real customG: root.customG
                property real customB: root.customB
                fragmentShader: Qt.resolvedUrl("siriGlow.v3.frag.qsb")
            }
        }
    }

    IpcHandler {
        target: "siriGlow"

        function tap(): void { root.tap() }
        function trigger(): void { root.trigger() }
        function stop(): void { root.stop() }
        function toggle(): void { root.toggle() }
        function demo(): void { root.startDemo() }
        function show(index: string): void { root.show(index) }
        function hide(): void { root.hide() }
        function showGlow(index: string): void { root.show(index) }
        function hideGlow(): void { root.hide() }
        function setColor(r: string, g: string, b: string): void { root.setColor(r, g, b) }
        function showColor(r: string, g: string, b: string): void { root.showColor(r, g, b) }
        function setPalette(index: string): void { root.setPalette(index) }
        function setHold(ms: string): void { root.holdMs = Number(ms) }
        function state(): string { return "palette=" + root.palette + " (" + root.paletteNames[root.palette] + ") active=" + root.active + " gain=" + root.gain }
    }
}
