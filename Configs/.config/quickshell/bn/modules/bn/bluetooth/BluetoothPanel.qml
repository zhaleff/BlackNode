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
 * Bluetooth panel: single M3E header, search + separated
 * device rows and per-device / adapter sheets. BlueZ state comes from the
 * Bluetooth service; only discovery is triggered through bluetoothctl.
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
    property bool toastError: false
    property string query: ""

    readonly property var adapter: Bluetooth.adapter
    readonly property bool enabled: Bluetooth.enabled
    readonly property bool isScanning: root.scanning || (root.adapter?.discovering ?? false)
    readonly property bool listsAvailable: root.adapter !== null && root.enabled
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

    readonly property real maxSurfaceHeight: Math.max(360, root.height - 96)
    readonly property real maxListHeight: Math.max(96,
        root.maxSurfaceHeight
        - 48
        - headerRow.implicitHeight
        - 10
        - searchRow.implicitHeight
        - 10
        - captionRow.implicitHeight
        - 10
        - 40) // room for the snackbar slot
    readonly property real listAreaHeight: {
        if (!root.listsAvailable) return 0;
        if (deviceList.count === 0) return emptyState.implicitHeight;
        return Math.max(76, Math.min(deviceList.contentHeight, root.maxListHeight));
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

    function showToast(message, isError) {
        root.toast = message;
        root.toastError = isError === true;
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
    }

    function toggleDevice(device) {
        if (!device || root.busyAddress.length > 0) return;
        root.busyAddress = device.address;
        busyTimer.restart();
        if (device.connected) {
            device.disconnect();
        } else if (device.paired || device.bonded) {
            device.trusted = true;
            device.connect();
        } else {
            device.trusted = true;
            device.pair();
        }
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
        interval: 8000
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
                if (!modelData.paired) return;
                if (!modelData.connected) {
                    root.busyAddress = modelData.address;
                    busyTimer.restart();
                    modelData.trusted = true;
                    modelData.connect();
                }
                root.showToast(`${modelData.name || "Device"} paired`);
            }
        }
    }

    PanelSurface {
        id: surface
        anchors.fill: parent
        opened: root.ready && !root.closing
        surfaceWidth: Math.min(parent.width - 48, 600)
        surfaceHeight: Math.min(root.maxSurfaceHeight, contentColumn.implicitHeight + 48)
        surfaceRadius: 32
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: 24
            }
            spacing: 14

            PanelHeader {
                id: headerRow
                title: "Bluetooth"
                subtitle: root.adapter
                    ? `${root.enabled ? "On" : "Off"} · ${root.adapter.name}`
                    : "No adapter"
                icon: root.enabled ? "bluetooth" : "bluetooth_disabled"
                iconSize: 44
                iconPoints: 6
                titleSize: 22
                iconContainer: root.enabled
                    ? Appearance.m3colors.m3primaryContainer
                    : Appearance.m3colors.m3surfaceContainerHigh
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
                    id: scanButton
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: root.isScanning ? "progress_activity" : "radar"
                    label: root.isScanning ? "Scanning for devices" : "Scan for devices"
                    variant: root.isScanning ? "tonal" : "standard"
                    enabled: root.adapter !== null && root.enabled
                    onClicked: root.startScan()

                    NumberAnimation {
                        target: scanButton
                        property: "iconRotation"
                        from: 0
                        to: 360
                        duration: 900
                        loops: Animation.Infinite
                        running: root.isScanning
                        onRunningChanged: if (!running) scanButton.iconRotation = 0
                    }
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

            // Search + count flow straight into the M3E list.
            RowLayout {
                id: searchRow
                Layout.fillWidth: true
                visible: root.listsAvailable
                spacing: 10

                Item {
                    Layout.fillWidth: true
                    implicitHeight: 48

                    M3SearchField {
                        anchors.fill: parent
                        placeholder: "Search devices"
                        onTextChanged: root.query = text
                    }

                    M3LoadingIndicator {
                        anchors {
                            right: parent.right
                            rightMargin: 10
                            verticalCenter: parent.verticalCenter
                        }
                        visible: root.isScanning
                        size: 28
                        running: root.isScanning
                        label: "Scanning for Bluetooth devices"
                    }
                }
            }

            RowLayout {
                id: captionRow
                Layout.fillWidth: true
                visible: root.listsAvailable
                spacing: 7

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    text: "devices"
                    iconSize: 17
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    text: "Devices"
                    font.pixelSize: 13
                    font.weight: 700
                    color: Appearance.m3colors.m3onSurface
                }

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: countLabel.implicitWidth + 14
                    implicitHeight: 20
                    radius: 10
                    color: Appearance.m3colors.m3surfaceContainerHigh

                    StyledText {
                        id: countLabel
                        anchors.centerIn: parent
                        text: String(root.listDevices.length)
                        font.pixelSize: 10
                        font.weight: 700
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                Item { Layout.fillWidth: true }
                }

                Item {
                    id: listArea
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.listAreaHeight
                    visible: root.listsAvailable
                    clip: true

                    ListView {
                        id: deviceList
                        anchors.fill: parent
                        clip: true
                        spacing: 2
                        bottomMargin: 16
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.listDevices
                        PanelWheelHandler { flickable: deviceList }

                        add: Transition {
                            NumberAnimation {
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 220
                                easing.type: Easing.OutCubic
                            }
                        }
                        populate: Transition {
                            NumberAnimation {
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 260
                                easing.type: Easing.OutCubic
                            }
                        }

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

                    PanelEmptyState {
                        id: emptyState
                        anchors.fill: parent
                        visible: deviceList.count === 0
                        icon: root.query.length > 0 ? "search_off" : "bluetooth_searching"
                        title: root.query.length > 0 ? "No matches" : "No devices found"
                        message: root.isScanning
                            ? "Looking around for nearby devices…"
                            : root.query.length > 0
                                ? "Try a different name or address."
                                : "Scan again to discover pairable devices nearby."
                        actionLabel: root.isScanning || root.query.length > 0 ? "" : "Scan now"
                        actionIcon: "radar"
                        onActionRequested: root.startScan()
                    }

                    Rectangle {
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                        }
                        height: 16
                        visible: deviceList.count > 0
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 1.0; color: Appearance.m3colors.m3surface }
                        }
                    }
                }

            }

        // Floating toast: overlay, does not affect panel/layout size.
        Rectangle {
            id: toastPill
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: 18
            }
            z: 20
            width: toastRow.implicitWidth + 32
            height: 40
            radius: 20
            color: Appearance.m3colors.m3inverseSurface
            opacity: root.toast.length > 0 ? 1 : 0
            visible: opacity > 0

            Behavior on opacity { NumberAnimation { duration: 180 } }
            transform: Translate {
                y: root.toast.length > 0 ? 0 : 10
                Behavior on y {
                    NumberAnimation {
                        duration: 240
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.microBounce
                    }
                }
            }

            Row {
                id: toastRow
                anchors.centerIn: parent
                spacing: 8

                MaterialSymbol {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.toastError ? "error" : "check_circle"
                    iconSize: 17
                    color: root.toastError
                        ? Appearance.m3colors.m3error
                        : Appearance.m3colors.m3inversePrimary
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.toast
                    font.pixelSize: 12
                    font.weight: 600
                    color: Appearance.m3colors.m3inverseOnSurface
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
    }
}
