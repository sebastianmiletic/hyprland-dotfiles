import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services

StyledPopup {
    id: root

    popupBackgroundColor: Qt.rgba(0.03, 0.03, 0.04, 0.30)
    popupBorderColor: "transparent"
    popupShadow: false
    popupRadius: 28

    readonly property real cardWidth: 372
    property var stats: ({
        "gpu": { "percent": 0, "renderer": 0, "tiler": 0, "freq_mhz": 0, "used_kb": 0, "total_kb": 0 },
        "top_cpu": [],
        "top_mem": [],
        "mem": { "total_kb": 1, "available_kb": 0, "used_kb": 0, "process_total_kb": 0, "other_processes_kb": 0, "system_kb": 0 }
    })
    readonly property bool popupActive: root.hoverTarget ? root.hoverTarget.containsMouse : false

    function memText(kb) {
        const n = Number(kb) || 0;
        if (n >= 1024 * 1024) return (n / (1024 * 1024)).toFixed(1) + " GB";
        if (n >= 1024) return Math.max(1, Math.round(n / 1024)) + " MB";
        return Math.round(n) + " KB";
    }
    function cpuText(v) {
        const n = Number(v) || 0;
        if (n < 0.05) return "<0.1%";
        if (n < 10) return n.toFixed(1) + "%";
        return Math.round(n) + "%";
    }
    function memPct(kb) {
        const total = Number(root.stats.mem?.total_kb) || ResourceUsage.memoryTotal || 1;
        const pct = (Number(kb) / total) * 100;
        if (pct < 0.1) return "<0.1%";
        if (pct < 10) return pct.toFixed(1) + "%";
        return Math.round(pct) + "%";
    }
    function cpuRows() {
        const rows = (root.stats.top_cpu || []).slice();
        rows.sort((a, b) => (Number(b.cpu) || 0) - (Number(a.cpu) || 0));
        return rows;
    }
    function ramRows() {
        const m = root.stats.mem || {};
        const rows = (root.stats.top_mem || []).map(x => ({
            name: x.name,
            mem_kb: Number(x.mem_kb) || 0
        }));
        const other = Number(m.other_processes_kb) || 0;
        const system = Number(m.system_kb) || 0;
        if (other > 0) rows.push({ name: "Other apps", mem_kb: other });
        if (system > 0) rows.push({ name: "System & cache", mem_kb: system });
        rows.sort((a, b) => b.mem_kb - a.mem_kb);
        return rows;
    }
    function memSummary() {
        const m = root.stats.mem || {};
        if (!m.total_kb) return "";
        const g = kb => (Number(kb) / 1048576).toFixed(1);
        return `Used ${g(m.used_kb)} of ${g(m.total_kb)} GB  ·  available ${g(m.available_kb)} GB\nApps ${g(m.process_total_kb)} GB  ·  system / shared / cache ${g(m.system_kb)} GB`;
    }
    function gpuDetail() {
        const g = root.stats.gpu || {};
        return `renderer ${g.renderer ?? 0}%  ·  tiler ${g.tiler ?? 0}%  ·  ${g.freq_mhz ?? 0} MHz  ·  ${memText(g.used_kb)} / ${memText(g.total_kb)}`;
    }
    function appIconSource(name) {
        const key = String(name || "").toLowerCase();
        const map = {
            "firefox": "firefox",
            "opencode": "opencode",
            "codex": "codex",
            "quickshell": "org.quickshell",
            "hyprland": "hyprland",
            "kitty": "kitty",
            "blender": "blender",
            "steam": "steam",
        };
        const iconName = map[key] || "";
        if (!iconName) return "";
        return Quickshell.iconPath(iconName, "");
    }
    function fallbackIconFor(name) {
        switch (String(name || "").toLowerCase()) {
            case "firefox": return "local_fire_department";
            case "opencode": return "code";
            case "codex": return "terminal";
            case "hyprland": return "desktop_windows";
            case "quickshell": return "widgets";
            case "kitty": return "terminal";
            case "blender": return "view_in_ar";
            case "steam": return "sports_esports";
            case "rclone": return "cloud_sync";
            case "age": return "lock";
            case "zstd": return "archive";
            case "tar": return "folder_zip";
            case "other apps": return "apps";
            case "system & cache": return "memory";
            default: return "terminal";
        }
    }

    Item {
        id: content
        implicitWidth: root.cardWidth
        implicitHeight: columnLayout.implicitHeight

        Process {
            id: statsProc
            command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/ii/scripts/resources/popup-stats.py"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const parsed = JSON.parse(text.trim());
                        if (parsed && parsed.gpu) root.stats = parsed;
                    } catch (e) {}
                }
            }
        }

        Timer {
            interval: 1600
            repeat: true
            running: root.popupActive
            triggeredOnStart: true
            onTriggered: if (!statsProc.running) statsProc.running = true
        }

        component MetricCell: ColumnLayout {
            id: cell
            property string icon: ""
            property string label: ""
            property string value: ""
            property real fraction: 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
            spacing: 3

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4
                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    text: cell.icon
                    iconSize: 13
                    color: Appearance.colors.colSubtext
                }
                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    text: cell.label
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    font.variableAxes: ({ "wght": 650, "wdth": 100 })
                    font.letterSpacing: 0.6
                    color: Appearance.colors.colSubtext
                }
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: cell.value
                font.pixelSize: 22
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 680, "wdth": 100 })
                color: Appearance.colors.colOnLayer0
            }
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 46
                Layout.preferredHeight: 3
                radius: 1.5
                color: Qt.rgba(1, 1, 1, 0.10)
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, cell.fraction))
                    height: parent.height
                    radius: parent.radius
                    color: Qt.rgba(1, 1, 1, 0.82)
                }
            }
        }

        component VDivider: Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 50
            Layout.alignment: Qt.AlignVCenter
            color: Qt.rgba(1, 1, 1, 0.075)
        }

        component Separator: Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            color: Qt.rgba(1, 1, 1, 0.075)
        }

        component SectionTitle: RowLayout {
            property string icon: ""
            property string label: ""
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            Layout.topMargin: 2
            spacing: 6
            MaterialSymbol {
                text: parent.icon
                iconSize: 14
                color: Appearance.colors.colSubtext
            }
            StyledText {
                text: parent.label
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 720, "wdth": 100 })
                font.letterSpacing: 0.8
                color: Appearance.colors.colSubtext
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                Layout.leftMargin: 4
                color: Qt.rgba(1, 1, 1, 0.07)
            }
        }

        component ProcRow: RowLayout {
            id: row
            property string procName: ""
            property string value: ""
            property string meta: ""
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            Layout.preferredHeight: 30
            spacing: 9

            Item {
                id: procIcon
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                Layout.alignment: Qt.AlignVCenter
                readonly property string iconSrc: root.appIconSource(row.procName)
                Rectangle {
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    radius: 12
                    visible: procIcon.iconSrc.length === 0
                    color: Qt.rgba(1, 1, 1, 0.06)
                }
                Loader {
                    anchors.centerIn: parent
                    active: procIcon.iconSrc.length > 0
                    sourceComponent: IconImage {
                        implicitSize: 19
                        source: procIcon.iconSrc
                    }
                }
                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: procIcon.iconSrc.length === 0
                    text: root.fallbackIconFor(row.procName)
                    iconSize: 15
                    color: Appearance.colors.colSubtext
                }
            }
            StyledText {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: row.procName
                elide: Text.ElideRight
                font.pixelSize: 12
                font.weight: Font.Medium
                font.variableAxes: ({ "wght": 520, "wdth": 100 })
                color: Appearance.colors.colOnLayer0
            }
            StyledText {
                Layout.preferredWidth: 54
                Layout.alignment: Qt.AlignVCenter
                horizontalAlignment: Text.AlignRight
                text: row.value
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 620, "wdth": 100 })
                color: Appearance.colors.colOnLayer0
            }
            StyledText {
                Layout.preferredWidth: 62
                Layout.alignment: Qt.AlignVCenter
                horizontalAlignment: Text.AlignRight
                text: row.meta
                font.pixelSize: 10
                color: Appearance.colors.colSubtext
            }
        }

        ColumnLayout {
            id: columnLayout
            width: root.cardWidth
            spacing: 9

            // One large clean glass summary pill with four metrics.
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 98
                Layout.topMargin: 2
                radius: 26
                color: Qt.rgba(1, 1, 1, 0.065)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.085)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    anchors.topMargin: 12
                    anchors.bottomMargin: 12
                    spacing: 0

                    MetricCell {
                        icon: "speed"; label: "CPU"
                        value: Math.round((ResourceUsage.cpuUsage || 0) * 100) + "%"
                        fraction: ResourceUsage.cpuUsage || 0
                    }
                    VDivider {}
                    MetricCell {
                        icon: "memory"; label: "RAM"
                        value: Math.round((ResourceUsage.memoryUsedPercentage || 0) * 100) + "%"
                        fraction: ResourceUsage.memoryUsedPercentage || 0
                    }
                    VDivider {}
                    MetricCell {
                        icon: "swap_horiz"; label: "SWAP"
                        value: Math.round((ResourceUsage.swapUsedPercentage || 0) * 100) + "%"
                        fraction: ResourceUsage.swapUsedPercentage || 0
                    }
                    VDivider {}
                    MetricCell {
                        icon: "developer_board"; label: "GPU"
                        value: (root.stats.gpu?.percent ?? 0) + "%"
                        fraction: (root.stats.gpu?.percent ?? 0) / 100
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 10
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                lineHeight: 1.15
                text: root.memSummary()
                font.pixelSize: 10
                color: Appearance.colors.colSubtext
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 7
                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    text: "developer_board"
                    iconSize: 14
                    color: Appearance.colors.colSubtext
                }
                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    text: "GPU " + (root.stats.gpu?.percent ?? 0) + "%"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.variableAxes: ({ "wght": 600, "wdth": 100 })
                    color: Appearance.colors.colOnLayer0
                }
                StyledText {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    text: root.gpuDetail()
                    font.pixelSize: 10
                    color: Appearance.colors.colSubtext
                }
            }

            Separator {}

            SectionTitle { icon: "speed"; label: "TOP CPU" }
            Repeater {
                model: root.cpuRows()
                delegate: ProcRow {
                    procName: modelData.name
                    value: root.cpuText(modelData.cpu)
                    meta: root.memText(modelData.mem_kb)
                }
            }

            Separator {}

            SectionTitle { icon: "memory"; label: "TOP RAM" }
            Repeater {
                model: root.ramRows()
                delegate: ProcRow {
                    procName: modelData.name
                    value: root.memPct(modelData.mem_kb)
                    meta: root.memText(modelData.mem_kb)
                }
            }
        }
    }
}
