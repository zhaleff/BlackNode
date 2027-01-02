// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import Quickshell
import Quickshell.Io

/**
 * Gamma / color temperature control through hyprsunset. The selected night
 * light mode, temperature and gamma are persisted as one small JSON state.
 */
Singleton {
    id: root
    signal gammaChangeAttempt()
    signal temperatureChanged()

    readonly property real gammaLowerLimit: 25
    readonly property int minTemperature: 2500
    readonly property int maxTemperature: 6500
    readonly property int defaultColorTemperature: 6000
    readonly property string storageDir: `${Quickshell.env("XDG_DATA_HOME") || `${Directories.home}/.local/share`}/blacknode`
    readonly property string storagePath: `${root.storageDir}/night.json`

    property int colorTemperature: 3500
    property int gamma: 100
    property bool temperatureActive: false
    property bool ready: false
    property bool loaded: false
    property bool applyingState: false

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function clampTemperature(value) {
        const kelvin = Math.round(Number(value) || root.colorTemperature);
        return Math.max(root.minTemperature, Math.min(root.maxTemperature, kelvin));
    }

    function startHyprsunset() {
        Quickshell.execDetached(["bash", "-c", "pidof hyprsunset || hyprsunset"]);
    }

    function applyHyprsunset() {
        const temp = root.temperatureActive ? root.colorTemperature : root.defaultColorTemperature;
        Quickshell.execDetached(["bash", "-c",
            `pidof hyprsunset >/dev/null || { hyprsunset >/dev/null 2>&1 & sleep 0.2; }; `
            + `hyprctl hyprsunset gamma ${root.gamma} >/dev/null 2>&1; `
            + `hyprctl hyprsunset temperature ${temp} >/dev/null 2>&1`]);
    }

    function loadConfig(raw) {
        let parsed = {};
        try {
            parsed = JSON.parse(raw);
        } catch (error) {
            parsed = {};
        }
        root.applyingState = true;
        root.colorTemperature = root.clampTemperature(parsed.temperature ?? root.colorTemperature);
        root.gamma = Math.max(root.gammaLowerLimit, Math.min(100, Math.round(Number(parsed.gamma) || 100)));
        root.temperatureActive = parsed.active === true;
        root.applyingState = false;
        root.loaded = true;
        root.applyHyprsunset();
    }

    function load() {
        root.startHyprsunset();
    }

    function toggleTemperature(active = undefined) {
        const next = active !== undefined ? active : !root.temperatureActive;
        if (next === root.temperatureActive) return;
        root.temperatureActive = next;
        root.applyHyprsunset();
        root.temperatureChanged();
    }

    function enableTemperature() {
        root.toggleTemperature(true);
    }

    function disableTemperature() {
        root.toggleTemperature(false);
    }

    function setTemperature(kelvin) {
        root.colorTemperature = root.clampTemperature(kelvin);
        root.temperatureActive = true;
        root.applyHyprsunset();
        root.temperatureChanged();
    }

    function setGamma(value) {
        root.gamma = Math.max(root.gammaLowerLimit, Math.min(100, Math.round(Number(value) || 100)));
        root.gammaChangeAttempt();
        root.applyHyprsunset();
    }

    function save() {
        if (saveProc.running) {
            saveTimer.restart();
            return;
        }
        const json = JSON.stringify({
            active: root.temperatureActive,
            temperature: root.colorTemperature,
            gamma: root.gamma
        });
        saveProc.command = ["bash", "-c",
            `mkdir -p ${root.shellQuote(root.storageDir)}`
            + ` && tmp=$(mktemp ${root.shellQuote(root.storageDir + "/.night.XXXXXX")})`
            + ` && printf '%s' ${root.shellQuote(json)} > "$tmp"`
            + ` && mv "$tmp" ${root.shellQuote(root.storagePath)}`];
        saveProc.running = true;
    }

    onColorTemperatureChanged: if (root.loaded && !root.applyingState) saveTimer.restart()
    onGammaChanged: if (root.loaded && !root.applyingState) saveTimer.restart()
    onTemperatureActiveChanged: if (root.loaded && !root.applyingState) saveTimer.restart()

    Timer {
        id: saveTimer
        interval: 180
        onTriggered: root.save()
    }

    Component.onCompleted: prepareProc.running = true

    Process {
        id: prepareProc
        command: ["bash", "-c",
            `mkdir -p ${root.shellQuote(root.storageDir)}`
            + ` && { [ -f ${root.shellQuote(root.storagePath)} ]`
            + ` || printf '%s' '{"active":false,"temperature":3500,"gamma":100}' > ${root.shellQuote(root.storagePath)}; }`]
        onExited: exitCode => root.ready = exitCode === 0
    }

    FileView {
        id: configFile
        path: root.ready ? root.storagePath : ""
        onLoaded: root.loadConfig(configFile.text())
        onLoadFailed: error => {
            root.loaded = true;
            root.applyHyprsunset();
        }
    }

    Process {
        id: saveProc
    }
}
