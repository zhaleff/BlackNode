import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

/**
 * Bluetooth panel: adapter hero, searchable inline device list and per-device
 * settings sheets. BlueZ state comes from the Bluetooth service; only
 * discovery is triggered through bluetoothctl.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property bool scanning: false
    property string busyAddress: ""
    property string selectedDeviceAddress: ""
    property bool adapterSheetOpen: false
    property string toast: ""
    property string query: ""

    readonly property var adapter: Bluetooth.adapter
    readonly property bool enabled: Bluetooth.enabled
    readonly property bool isScanning: root.scanning || (root.adapter?.discovering ?? false)
    readonly property var allDevices: Bluetooth.devices ?? []
    readonly property int connectedCount: root.allDevices.filter(device => device.connected).length
    readonly property int pairedCount: root.allDevices.filter(device => device.paired || device.bonded).length
    readonly property int nearbyCount: root.allDevices.filter(device => !device.paired && !device.bonded).length
    readonly property var selectedDevice: {
        if (root.selectedDeviceAddress.length === 0) return null;
        return root.allDevices.find(device => device.address === root.selectedDeviceAddress) ?? null;
    }
    readonly property var primaryDevice: {
        const connected = root.allDevices.filter(device => device.connected);
        if (connected.length === 0) return null;
        return connected.sort((a, b) =>
            (b.batteryAvailable ? b.battery : -1) - (a.batteryAvailable ? a.battery : -1))[0];
    }
    readonly property var listDevices: {
        const needle = root.query.trim().toLowerCase();
        return root.allDevices
            .filter(device => root.matches(device, needle))
            .slice()
            .sort((a, b) =>
                (b.connected ? 1 : 0) - (a.connected ? 1 : 0)
                || ((b.paired || b.bonded) ? 1 : 0) - ((a.paired || a.bonded) ? 1 : 0)
                || String(a.name || a.address).localeCompare(String(b.name || b.address)));
    }

    function matches(device, needle) {
        if (needle.length === 0) return true;
        const haystack = `${device.name ?? ""} ${device.deviceName ?? ""} ${device.address ?? ""}`.toLowerCase();
        return haystack.includes(needle);
    }

    function deviceIcon(device) {
        const icon = String(device?.icon ?? "").toLowerCase();
        if (icon.includes("headset") || icon.includes("headphone") || icon.includes("audio")) return "headphones";
        if (icon.includes("mouse")) return "mouse";
        if (icon.includes("keyboard")) return "keyboard";
        if (icon.includes("phone")) return "smartphone";
        if (icon.includes("computer")) return "computer";
        if (icon.includes("speaker")) return "speaker";
        if (icon.includes("game")) return "sports_esports";
        return "bluetooth";
    }

    function closePanel() {
        if (root.closing) return;
        root.closing = true;
    }

    function requestClose() {
        if (root.selectedDeviceAddress !== "" || root.adapterSheetOpen) {
            root.selectedDeviceAddress = "";
            root.adapterSheetOpen = false;
            return;
        }
        root.closePanel();
    }

    function showToast(message) {
        root.toast = message;
        toastTimer.restart();
    }

    function togglePower() {
        if (!root.adapter) return;
        root.adapter.enabled = !root.adapter.enabled;
        root.showToast(root.adapter.enabled ? "Bluetooth on" : "Bluetooth off");
    }

    function startScan() {
        if (root.isScanning || !root.enabled) return;
        scanProc.running = true;
        root.showToast("Scanning for devices");
    }

    function toggleDevice(device) {
        if (!device) return;
        root.busyAddress = device.address;
        busyTimer.restart();
        if (device.connected) device.disconnect();
        else if (device.paired || device.bonded) device.connect();
        else device.pair();
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:bluetooth"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Component.onCompleted: {
        readyTimer.start();
        Bluetooth.active = true;
    }

    Component.onDestruction: Bluetooth.active = false

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            if (root.enabled) root.startScan();
        }
    }

    Timer {
        id: toastTimer
        interval: 2200
        onTriggered: root.toast = ""
    }

    Timer {
        id: busyTimer
        interval: 3500
        onTriggered: root.busyAddress = ""
    }

    Process {
        id: scanProc
        command: ["bluetoothctl", "--timeout", "12", "scan", "on"]
        onRunningChanged: root.scanning = running
    }

    Connections {
        target: root.adapter

        function onDiscoveringChanged() {
            if (root.adapter?.discovering) root.scanning = true;
        }
    }

    Instantiator {
        model: root.allDevices

        delegate: Connections {
            required property var modelData

            target: modelData

            function onConnectedChanged() {
                if (root.busyAddress === modelData.address) root.busyAddress = "";
                root.showToast(modelData.connected
                    ? `${modelData.name || "Device"} connected`
                    : `${modelData.name || "Device"} disconnected`);
            }

            function onPairedChanged() {
                if (modelData.paired) root.showToast(`${modelData.name || "Device"} paired`);
            }
        }
    }

    PanelSurface {
        id: surface
        anchors.fill: parent
        opened: root.ready && !root.closing
        surfaceWidth: Math.min(parent.width - 64, 760)
        surfaceHeight: Math.max(240, Math.min(parent.height - 100, contentColumn.implicitHeight + 40))
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 12

            PanelHeader {
                title: "Bluetooth"
                subtitle: root.adapter
                    ? `${root.enabled ? "On" : "Off"} · ${root.adapter.name}`
                    : "No adapter"
                icon: "bluetooth"
                iconPoints: 6
                iconContainer: root.enabled
                    ? Appearance.m3colors.m3primaryContainer
                    : Appearance.m3colors.m3surfaceContainerHighest
                iconColor: root.enabled
                    ? Appearance.m3colors.m3onPrimaryContainer
                    : Appearance.m3colors.m3onSurfaceVariant

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: root.enabled ? "bluetooth_disabled" : "bluetooth"
                    label: root.enabled ? "Turn Bluetooth off" : "Turn Bluetooth on"
                    enabled: root.adapter !== null
                    onClicked: root.togglePower()
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "tune"
                    label: "Adapter settings"
                    enabled: root.adapter !== null
                    onClicked: root.adapterSheetOpen = true
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close Bluetooth"
                    onClicked: root.closePanel()
                }
            }

            M3Card {
                Layout.fillWidth: true
                visible: root.adapter !== null
                padding: 16

                RowLayout {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                    }
                    spacing: 14

                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 54
                        implicitHeight: 54

                        CookieShape {
                            anchors.fill: parent
                            points: 6
                            color: root.primaryDevice
                                ? Appearance.m3colors.m3secondaryContainer
                                : root.enabled
                                    ? Appearance.m3colors.m3primaryContainer
                                    : Appearance.m3colors.m3surfaceContainerHighest

                            Behavior on color {
                                ColorAnimation { duration: 280 }
                            }

                            NumberAnimation on rotation {
                                running: root.enabled
                                loops: Animation.Infinite
                                from: 0
                                to: 360
                                duration: 12000
                            }

                            SequentialAnimation on scale {
                                running: root.isScanning
                                loops: Animation.Infinite
                                NumberAnimation { to: 1.08; duration: 700; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                                onRunningChanged: if (!running) parent.scale = 1
                            }
                        }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: root.primaryDevice
                                ? root.deviceIcon(root.primaryDevice)
                                : root.enabled ? "bluetooth" : "bluetooth_disabled"
                            iconSize: 25
                            color: root.primaryDevice
                                ? Appearance.m3colors.m3onSecondaryContainer
                                : root.enabled
                                    ? Appearance.m3colors.m3onPrimaryContainer
                                    : Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 4

                        StyledText {
                            Layout.fillWidth: true
                            text: root.primaryDevice
                                ? (root.primaryDevice.name || root.primaryDevice.address)
                                : root.enabled ? "Bluetooth is on" : "Bluetooth is off"
                            font.pixelSize: 18
                            font.weight: 700
                            elide: Text.ElideRight
                            color: Appearance.m3colors.m3onSurface
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            M3CountChip {
                                visible: root.primaryDevice
                                    && root.primaryDevice.batteryAvailable === true
                                icon: "battery_full"
                                text: `${root.primaryDevice ? Math.round(root.primaryDevice.battery * 100) : 0}%`
                            }

                            M3CountChip {
                                visible: root.primaryDevice !== null
                                icon: "link"
                                text: "Connected"
                            }

                            M3CountChip {
                                visible: root.primaryDevice !== null
                                icon: "tag"
                                text: String(root.primaryDevice?.address ?? "").slice(0, 8)
                            }

                            M3CountChip {
                                visible: root.primaryDevice === null
                                icon: "bookmark"
                                text: `${root.pairedCount} saved`
                            }

                            M3CountChip {
                                visible: root.primaryDevice === null
                                icon: "bluetooth_searching"
                                text: `${root.nearbyCount} nearby`
                            }

                            Item { Layout.fillWidth: true }
                        }
                    }

                    M3IconButton {
                        Layout.alignment: Qt.AlignVCenter
                        visible: root.primaryDevice !== null
                        implicitWidth: 36
                        implicitHeight: 36
                        iconSize: 18
                        icon: "settings"
                        label: "Device settings"
                        onClicked: root.selectedDeviceAddress = root.primaryDevice.address
                    }

                    M3Button {
                        Layout.alignment: Qt.AlignVCenter
                        visible: root.primaryDevice !== null
                        label: "Disconnect"
                        icon: "link_off"
                        variant: "tonal"
                        buttonHeight: 36
                        iconSize: 15
                        labelSize: 11
                        onClicked: root.toggleDevice(root.primaryDevice)
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                visible: root.adapter === null
                text: "No Bluetooth adapter found"
                font.pixelSize: 12
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: 0.8
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                M3SearchField {
                    Layout.fillWidth: true
                    placeholder: "Search devices"
                    onTextChanged: root.query = text
                }

                Item {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 40
                    implicitHeight: 40

                    M3IconButton {
                        anchors.fill: parent
                        visible: !root.isScanning
                        implicitWidth: 40
                        implicitHeight: 40
                        icon: "radar"
                        label: "Scan for devices"
                        enabled: root.enabled
                        onClicked: root.startScan()
                    }

                    M3LoadingIndicator {
                        anchors.centerIn: parent
                        visible: root.isScanning
                        contained: true
                        size: 32
                        running: root.isScanning
                        label: "Scanning for Bluetooth devices"
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: 8

                MaterialSymbol {
                    text: "devices"
                    iconSize: 16
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                StyledText {
                    text: "Devices"
                    font.pixelSize: 13
                    font.weight: 700
                    color: Appearance.m3colors.m3onSurface
                }

                M3CountChip {
                    text: root.listDevices.length
                }

                Item { Layout.fillWidth: true }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(120, Math.min(deviceList.contentHeight, 320))

                ListView {
                    id: deviceList
                    anchors.fill: parent
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.listDevices
                    PanelWheelHandler { flickable: deviceList }

                    delegate: Item {
                        id: deviceWrapper
                        required property int index
                        required property var modelData

                        width: ListView.view.width
                        implicitHeight: deviceRow.implicitHeight

                        BluetoothDeviceRow {
                            id: deviceRow
                            width: parent.width
                            device: deviceWrapper.modelData
                            index: deviceWrapper.index
                            count: root.listDevices.length
                            busy: root.busyAddress === deviceWrapper.modelData.address
                            onToggleRequested: root.toggleDevice(deviceWrapper.modelData)
                            onDetailsRequested: root.selectedDeviceAddress = deviceWrapper.modelData.address
                        }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - 24
                    visible: deviceList.count === 0
                    spacing: 4

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.length > 0 ? "No matches" : "No devices"
                        font.pixelSize: 12
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: root.isScanning ? "Looking around..."
                            : root.enabled ? "Press the scan icon to look for devices."
                                : "Turn Bluetooth on first."
                        font.pixelSize: 10
                        color: Appearance.m3colors.m3onSurfaceVariant
                        opacity: 0.7
                    }
                }
            }
        }

        BluetoothDeviceSheet {
            anchors.fill: parent
            z: 10
            device: root.selectedDevice
            busy: root.busyAddress === root.selectedDeviceAddress
            onCloseRequested: root.selectedDeviceAddress = ""
            onToggleRequested: root.toggleDevice(root.selectedDevice)
            onForgetRequested: {
                if (!root.selectedDevice) return;
                root.selectedDevice.forget();
                root.selectedDeviceAddress = "";
                root.showToast("Device forgotten");
            }
        }

        BluetoothAdapterSheet {
            anchors.fill: parent
            z: 10
            adapter: root.adapter
            open: root.adapterSheetOpen
            onCloseRequested: root.adapterSheetOpen = false
        }

        Rectangle {
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: 14
            }
            z: 20
            width: toastLabel.implicitWidth + 28
            height: 32
            radius: 16
            color: Appearance.m3colors.m3inverseSurface
            opacity: root.toast.length > 0 ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }

            StyledText {
                id: toastLabel
                anchors.centerIn: parent
                text: root.toast
                font.pixelSize: 11
                font.weight: 600
                color: Appearance.m3colors.m3inverseOnSurface
            }
        }
    }
}
