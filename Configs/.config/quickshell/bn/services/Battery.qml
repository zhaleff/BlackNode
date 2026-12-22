pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool available: device?.isPresent ?? false
    readonly property real percentage: Math.round((device?.percentage ?? 0) * 100)
    readonly property bool charging: device?.state === UPowerDeviceState.Charging
        || device?.state === UPowerDeviceState.FullyCharged
    readonly property bool plugged: !UPower.onBattery

    property string alert: ""
    property var _announcedThisDischarge: ({})
    property bool _plugged: false
    // Ignore the initial plug state reported right after launch.
    property bool _settled: false

    property var options: ({})
    readonly property int warnAt: Math.max(1, Math.min(99, options.warnAt ?? 20))
    readonly property int criticalAt: Math.max(1, Math.min(root.warnAt, options.criticalAt ?? 10))
    readonly property bool soundEnabled: options.sound ?? true

    signal batteryAlert(string kind)

    readonly property string configPath: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const base = xdg && xdg.length > 0 ? xdg : Quickshell.env("HOME") + "/.config";
        return base + "/blacknode/battery.json";
    }

    FileView {
        id: configFile
        path: root.configPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root._load(text())
        onTextChanged: root._load(text())
    }

    function _load(raw) {
        try {
            root.options = JSON.parse(raw);
        } catch (e) {
            root.options = {};
        }
    }

    Timer {
        interval: 3000
        running: true
        onTriggered: root._settled = true
    }

    onPluggedChanged: {
        if (root.plugged) {
            root._announcedThisDischarge = {};
            if (root._settled && !root._plugged) {
                root._announce("plugged");
                root._playSound("plugged");
            }
        } else {
            root.alert = "";
        }
        root._plugged = root.plugged;
    }

    onPercentageChanged: root._evaluate()

    function _evaluate() {
        if (!root.available || root.plugged) return;
        const percent = root.percentage;
        const critical = percent <= root.criticalAt;
        const kind = critical ? "critical" : percent <= root.warnAt ? "warning" : "";
        if (!kind || root._announcedThisDischarge[kind]) return;
        root._announcedThisDischarge[kind] = true;
        root._announce(kind);
        if (critical) root._playSound("critical");
    }

    function _announce(kind) {
        root.alert = kind;
        root.batteryAlert(kind);
    }

    function _playSound(kind) {
        if (!root.soundEnabled) return;
        soundPlayer.exec(["pw-play", "--volume=0.35", Quickshell.shellPath(`assets/sounds/battery-${kind}.wav`)]);
    }

    Process {
        id: soundPlayer
        running: false
    }
}
