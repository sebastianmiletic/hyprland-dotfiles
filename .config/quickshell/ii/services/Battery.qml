pragma Singleton

import qs.services
import qs.modules.common
import Quickshell
import Quickshell.Services.UPower
import QtQuick
import Quickshell.Io

Singleton {
    id: root
    property bool available: UPower.displayDevice.isLaptopBattery
    property var chargeState: UPower.displayDevice.state
    property bool isCharging: chargeState == UPowerDeviceState.Charging
    property bool isPluggedIn: isCharging || chargeState == UPowerDeviceState.PendingCharge
    property real percentage: UPower.displayDevice?.percentage ?? 1
    readonly property bool allowAutomaticSuspend: Config.options.battery.automaticSuspend
    readonly property bool soundEnabled: Config.options.sounds.battery
    readonly property real automaticPowerSaverThreshold: 0.20
    readonly property bool powerSaverActive: PowerProfiles.profile === PowerProfile.PowerSaver
    property bool automaticPowerSaverEngaged: false

    property bool isLow: available && (percentage <= Config.options.battery.low / 100)
    property bool isCritical: available && (percentage <= Config.options.battery.critical / 100)
    property bool isSuspending: available && (percentage <= Config.options.battery.suspend / 100)
    property bool isFull: available && (percentage >= Config.options.battery.full / 100)

    property bool isLowAndNotCharging: isLow && !isCharging
    property bool isCriticalAndNotCharging: isCritical && !isCharging
    property bool isSuspendingAndNotCharging: allowAutomaticSuspend && isSuspending && !isCharging
    property bool isFullAndCharging: isFull && isCharging

    property real energyRate: UPower.displayDevice.changeRate
    property real timeToEmpty: UPower.displayDevice.timeToEmpty
    property real timeToFull: UPower.displayDevice.timeToFull

    // Live estimate from the battery's own energy_now / power_now telemetry.
    // Because power_now is measured battery draw, this reacts immediately to
    // brightness changes, Power Saver / Balanced / Performance profiles, and
    // GPU/CPU load. Fallback to UPower values if sysfs is unavailable.
    property real livePowerW: Math.abs(energyRate)
    property real estimatedTimeToEmpty: timeToEmpty
    property real estimatedTimeToFull: timeToFull
    property bool liveBatteryValid: false

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!batterySysfsProc.running) batterySysfsProc.running = true
    }

    Process {
        id: batterySysfsProc
        command: ["bash", "-c", "for f in energy_now energy_full power_now status; do cat /sys/class/power_supply/macsmc-battery/$f 2>/dev/null || echo 0; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length < 4) return;
                const energyWh = Number(lines[0]) / 1e6;
                const fullWh = Number(lines[1]) / 1e6;
                const powerW = Math.abs(Number(lines[2])) / 1e6;
                const status = lines[3].trim();
                if (!Number.isFinite(energyWh) || !Number.isFinite(fullWh) || !Number.isFinite(powerW) || powerW <= 0.05) {
                    root.liveBatteryValid = false;
                    root.livePowerW = Math.abs(root.energyRate);
                    root.estimatedTimeToEmpty = root.timeToEmpty;
                    root.estimatedTimeToFull = root.timeToFull;
                    return;
                }
                root.liveBatteryValid = true;
                root.livePowerW = powerW;
                if (status === "Discharging") {
                    root.estimatedTimeToEmpty = Math.max(0, energyWh / powerW * 3600);
                    root.estimatedTimeToFull = root.timeToFull;
                } else if (status === "Charging") {
                    root.estimatedTimeToFull = Math.max(0, (fullWh - energyWh) / powerW * 3600);
                    root.estimatedTimeToEmpty = root.timeToEmpty;
                } else if (status === "Full") {
                    root.estimatedTimeToEmpty = 0;
                    root.estimatedTimeToFull = 0;
                }
            }
        }
    }

    function setPowerSaver(enabled, automatic = false) {
        PowerProfiles.profile = enabled ? PowerProfile.PowerSaver : PowerProfile.Balanced;
        root.automaticPowerSaverEngaged = enabled && automatic;
    }

    function togglePowerSaver() {
        // A direct click is an explicit user choice and takes ownership away
        // from the automatic threshold until the battery state changes again.
        const enable = !root.powerSaverActive;
        root.automaticPowerSaverEngaged = false;
        PowerProfiles.profile = enable ? PowerProfile.PowerSaver : PowerProfile.Balanced;
    }

    function updateAutomaticPowerSaver() {
        if (!root.available) return;

        const shouldSave = !root.isPluggedIn
            && root.percentage < root.automaticPowerSaverThreshold;

        if (shouldSave) {
            if (!root.powerSaverActive) {
                root.setPowerSaver(true, true);
            } else {
                // Preserve ownership across a shell reload that happens while
                // the battery is already below the automatic threshold.
                root.automaticPowerSaverEngaged = true;
            }
        } else if (!shouldSave && root.automaticPowerSaverEngaged) {
            root.setPowerSaver(false, false);
        }
    }

    onPercentageChanged: root.updateAutomaticPowerSaver()

    property real health: (function() {
        const devList = UPower.devices.values;
        for (let i = 0; i < devList.length; ++i) {
            const dev = devList[i];
            if (dev.isLaptopBattery && dev.healthSupported) {
                const health = dev.healthPercentage;
                if (health === 0) {
                    return 0.01;
                } else if (health < 1) {
                    return health * 100;
                } else {
                    return health;
                }
            }
        }
        return 0;
    })()


    onIsLowAndNotChargingChanged: {
        if (!root.available || !isLowAndNotCharging) return;
        Quickshell.execDetached([
            "notify-send", 
            Translation.tr("Low battery"), 
            Translation.tr("Consider plugging in your device"), 
            "-u", "critical",
            "-a", "Shell",
            "--hint=int:transient:1",
        ])

        if (root.soundEnabled) Audio.playSystemSound("dialog-warning");
    }

    onIsCriticalAndNotChargingChanged: {
        if (!root.available || !isCriticalAndNotCharging) return;
        Quickshell.execDetached([
            "notify-send", 
            Translation.tr("Critically low battery"), 
            Translation.tr("Please charge!\nAutomatic suspend triggers at %1%").arg(Config.options.battery.suspend), 
            "-u", "critical",
            "-a", "Shell",
            "--hint=int:transient:1",
        ]);

        if (root.soundEnabled) Audio.playSystemSound("suspend-error");
    }

    onIsSuspendingAndNotChargingChanged: {
        if (root.available && isSuspendingAndNotCharging) {
            Quickshell.execDetached(["bash", "-c", `systemctl suspend || loginctl suspend`]);
        }
    }

    onIsFullAndChargingChanged: {
        if (!root.available || !isFullAndCharging) return;
        Quickshell.execDetached([
            "notify-send",
            Translation.tr("Battery full"),
            Translation.tr("Please unplug the charger"),
            "-a", "Shell",
            "--hint=int:transient:1",
        ]);

        if (root.soundEnabled) Audio.playSystemSound("complete");
    }

    onIsPluggedInChanged: {
        root.updateAutomaticPowerSaver();

        if (root.available && root.soundEnabled) {
            if (isPluggedIn) {
                Audio.playSystemSound("power-plug")
            } else {
                Audio.playSystemSound("power-unplug")
            }
        }
    }

    Component.onCompleted: Qt.callLater(root.updateAutomaticPowerSaver)
}
