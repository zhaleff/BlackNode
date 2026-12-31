pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth as Bluez

Singleton {
    id: root

    readonly property var adapter: Bluez.Bluetooth.defaultAdapter
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property var devices: Bluez.Bluetooth.devices.values

    property string eventIcon: ""
    property string eventTitle: ""
    property string eventDetail: ""
    signal notified()

    property bool active: false
    property bool _ready: false
    // address -> { connected, warning, critical }
    property var _state: ({})

    function _notify(icon, title, detail) {
        root.eventIcon = icon;
        root.eventTitle = title;
        root.eventDetail = detail;
        root.notified();
    }

    function _label(device) {
        return device.name || device.deviceName || device.address;
    }

    function _handleDevice(device) {
        const state = root._state[device.address] ?? (root._state[device.address] = {});
        const wasConnected = state.connected;
        state.connected = device.connected;

        if (!root._ready || wasConnected === undefined || wasConnected === device.connected || !root.enabled)
            return;

        if (!device.connected) {
            state.warning = false;
            state.critical = false;
            root._notify("bluetooth", "Disconnected", root._label(device));
            return;
        }

        const battery = device.batteryAvailable ? ` (${Math.round(device.battery * 100)}%)` : "";
        root._notify("bluetooth_connected", "Connected", root._label(device) + battery);
    }

    function _handleBattery(device) {
        if (!root._ready || !root.enabled || !device.connected || !device.batteryAvailable)
            return;

        const state = root._state[device.address] ?? (root._state[device.address] = {});
        const level = device.battery;
        const detail = `${root._label(device)} · ${Math.round(level * 100)}%`;

        if (level > 0.2) {
            state.warning = false;
            state.critical = false;
        } else if (level > 0.1) {
            state.critical = false;
            if (!state.warning) {
                state.warning = true;
                root._notify("battery_2_bar", "Battery low", detail);
            }
        } else if (!state.critical) {
            state.critical = true;
            state.warning = true;
            root._notify("battery_alert", "Battery critical", detail);
        }
    }

    Connections {
        target: root.adapter
        enabled: root.active
        function onEnabledChanged() {
            if (!root._ready) return;
            // While the panel is open it shows its own toast, so skip the OSD.
            if (root.active) return;
            if (root.enabled)
                root._notify("bluetooth", "Bluetooth on", "");
            else
                root._notify("bluetooth_disabled", "Bluetooth off", "");
        }
    }

    Instantiator {
        active: root.active
        model: root.devices
        delegate: Connections {
            required property var modelData
            target: modelData

            function onConnectedChanged() {
                root._handleDevice(modelData);
            }

            function onBatteryChanged() {
                root._handleBattery(modelData);
            }

            function onBatteryAvailableChanged() {
                root._handleBattery(modelData);
            }
        }
    }

    Timer {
        interval: 1500
        running: root.active
        onTriggered: {
            // Rebuild connection state but keep warning flags, otherwise
            // reopening the panel would repeat low-battery notifications.
            const previous = root._state;
            const next = {};
            for (const device of root.devices) {
                const old = previous[device.address];
                next[device.address] = {
                    connected: device.connected,
                    warning: old?.warning ?? false,
                    critical: old?.critical ?? false
                };
            }
            root._state = next;
            root._ready = true;
        }
    }
}
