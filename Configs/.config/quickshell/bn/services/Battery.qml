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

    // Detailed info (sysfs/upower)
    property string status: "Unknown"
    property string health: ""
    property real capacityHealth: 0
    property int cycleCount: -1
    property real energyNowWh: 0
    property real energyFullWh: 0
    property real energyFullDesignWh: 0
    property real energyRateW: 0
    property real voltageV: 0
    property real temperatureC: 0
    property string technology: ""
    property string modelName: ""
    property string vendor: ""
    property string chargeStartThreshold: ""
    property string chargeEndThreshold: ""
    property string timeRemaining: ""

    readonly property string healthLabel: {
        if (root.health.length > 0) return root.health;
        if (root.capacityHealth <= 0) return "Unknown";
        if (root.capacityHealth >= 80) return "Good";
        if (root.capacityHealth >= 60) return "Fair";
        return "Poor";
    }


    signal batteryAlert(string kind)

    readonly property string configPath: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const base = xdg && xdg.length > 0 ? xdg : Quickshell.env("HOME") + "/.config";
        return base + "/blacknode/battery.json";
    }

    function refreshDetails() {
        if (detailsProc.running) return;
        detailsProc.buffer = "";
        detailsProc.running = true;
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

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshDetails()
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

    Process {
        id: detailsProc
        property string buffer: ""
        command: ["bash", "-c", `
bat=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1)
if [ -z "$bat" ]; then exit 0; fi
get() { cat "$bat/$1" 2>/dev/null; }
echo "status=$(get status)"
echo "health=$(get health)"
echo "cycle_count=$(get cycle_count)"
echo "charge_full=$(get charge_full)"
echo "charge_full_design=$(get charge_full_design)"
echo "energy_full=$(get energy_full)"
echo "energy_full_design=$(get energy_full_design)"
echo "energy_now=$(get energy_now)"
echo "charge_now=$(get charge_now)"
echo "power_now=$(get power_now)"
echo "current_now=$(get current_now)"
echo "voltage_now=$(get voltage_now)"
echo "voltage_min_design=$(get voltage_min_design)"
echo "technology=$(get technology)"
echo "model_name=$(get model_name)"
echo "manufacturer=$(get manufacturer)"
echo "charge_start=$(get charge_control_start_threshold)"
echo "charge_end=$(get charge_control_end_threshold)"
echo "temp=$(get temp)"
# upower extras (time/capacity)
up=$(upower -e 2>/dev/null | grep BAT | head -n1)
if [ -n "$up" ]; then
  upower -i "$up" 2>/dev/null | awk -F: '
    /time to empty/ {gsub(/^[ \\t]+|[ \\t]+$/, "", $2); print "time_remaining="$2}
    /time to full/ {gsub(/^[ \\t]+|[ \\t]+$/, "", $2); print "time_remaining="$2}
    /capacity:/ && $0 !~ /level/ {gsub(/^[ \\t]+|[ \\t]+%$/, "", $2); print "capacity_health="$2}
    /energy-rate/ {gsub(/^[ \\t]+|[ \\t]+$/, "", $2); print "energy_rate="$2}
    /temperature/ {gsub(/^[ \\t]+|[ \\t]+$/, "", $2); print "up_temp="$2}
  '
fi
`]
        stdout: SplitParser {
            onRead: data => { detailsProc.buffer += data + "\n"; }
        }
        onExited: (exitCode, exitStatus) => {
            const lines = detailsProc.buffer.split("\n");
            let map = {};
            for (const line of lines) {
                const idx = line.indexOf("=");
                if (idx < 0) continue;
                const key = line.slice(0, idx).trim();
                const value = line.slice(idx + 1).trim();
                if (key.length > 0) map[key] = value;
            }

            if (map.status) root.status = map.status;
            if (map.health) root.health = map.health;
            if (map.technology) root.technology = map.technology;
            if (map.model_name) root.modelName = map.model_name;
            if (map.manufacturer) root.vendor = map.manufacturer;
            if (map.charge_start) root.chargeStartThreshold = map.charge_start;
            if (map.charge_end) root.chargeEndThreshold = map.charge_end;

            const cycle = parseInt(map.cycle_count || "-1");
            root.cycleCount = isNaN(cycle) ? -1 : cycle;

            const cap = parseFloat(map.capacity_health || "0");
            if (!isNaN(cap) && cap > 0) root.capacityHealth = cap;

            // energy in uWh or uAh; detect by presence
            const eNow = parseFloat(map.energy_now || "0");
            const eFull = parseFloat(map.energy_full || "0");
            const eFullDesign = parseFloat(map.energy_full_design || "0");
            if (eFull > 0) {
                root.energyNowWh = eNow / 1000000;
                root.energyFullWh = eFull / 1000000;
                root.energyFullDesignWh = eFullDesign / 1000000;
            } else {
                // charge-based (uAh) * voltage
                const cNow = parseFloat(map.charge_now || "0");
                const cFull = parseFloat(map.charge_full || "0");
                const cFullDesign = parseFloat(map.charge_full_design || "0");
                const v = parseFloat(map.voltage_now || "0");
                if (cFull > 0 && v > 0) {
                    root.energyNowWh = (cNow * v) / 1000000000000;
                    root.energyFullWh = (cFull * v) / 1000000000000;
                    root.energyFullDesignWh = (cFullDesign * v) / 1000000000000;
                }
            }

            const pNow = parseFloat(map.power_now || "0");
            if (pNow > 0) root.energyRateW = pNow / 1000000;
            else if (map.energy_rate) {
                const m = map.energy_rate.match(/([0-9.]+)/);
                if (m) root.energyRateW = parseFloat(m[1]);
            } else {
                const cNowA = parseFloat(map.current_now || "0");
                const vNow = parseFloat(map.voltage_now || "0");
                if (cNowA > 0 && vNow > 0) root.energyRateW = (cNowA * vNow) / 1000000000000;
            }

            const vNow = parseFloat(map.voltage_now || "0");
            if (vNow > 0) root.voltageV = vNow / 1000000;

            if (map.up_temp) {
                const m = map.up_temp.match(/([0-9.]+)/);
                if (m) root.temperatureC = parseFloat(m[1]);
            } else if (map.temp) {
                const t = parseFloat(map.temp);
                if (!isNaN(t) && t > 0) root.temperatureC = t > 200 ? t / 10 : t;
            }

            if (map.time_remaining) root.timeRemaining = map.time_remaining;
            else root.timeRemaining = "";

            // derive health if missing
            if (root.capacityHealth <= 0 && root.energyFullWh > 0 && root.energyFullDesignWh > 0) {
                root.capacityHealth = (root.energyFullWh / root.energyFullDesignWh) * 100;
            }
            if (root.health.length === 0 && root.capacityHealth > 0) {
                root.health = root.capacityHealth >= 80 ? "Good" : (root.capacityHealth >= 60 ? "Fair" : "Poor");
            }

            detailsProc.buffer = "";
        }
    }
}
