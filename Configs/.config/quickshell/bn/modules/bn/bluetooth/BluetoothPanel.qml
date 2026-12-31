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
    property string busyAction: ""
    property string busyDeviceName: ""
    property string lastError: ""
    property string lastErrorAddress: ""

    readonly property var adapter: Bluetooth.adapter
    readonly property bool enabled: Bluetooth.enabled
    readonly property bool isScanning: root.scanning || (root.adapter?.discovering ?? false)
    readonly property bool listsAvailable: root.adapter !== null && root.enabled
    readonly property var allDevices: Bluetooth.devices ?? []
    readonly property var selectedDevice: {
        if (root.selectedDeviceAddress.length === 0) return null;
        return root.allDevices.find(device => device.address === root.selectedDeviceAddress) ?? null;
    }
    readonly property real toastTextMaxWidth: Math.max(80,
        Math.min(360, surface.width - 32 - 8 - 17 - 16))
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

    readonly property real maxSurfaceHeight: Math.max(240, root.height - 96)
    // Height budget: 24 px margins on both sides plus the three visible gaps
    // between header, search, caption and list in contentColumn.
    readonly property real maxListHeight: Math.max(0,
        root.maxSurfaceHeight
        - 48
        - headerRow.implicitHeight
        - searchRow.implicitHeight
        - captionRow.implicitHeight
        - contentColumn.spacing * 3)
    readonly property real listAreaHeight: {
        if (!root.listsAvailable) return 0;
        const content = deviceList.count === 0 ? emptyState.implicitHeight : deviceList.contentHeight;
        return Math.min(root.maxListHeight, Math.max(76, content));
    }

    onListDevicesChanged: navigation.clamp()
    onSelectedDeviceAddressChanged: navigation.clamp()

    function matches(device, needle) {
        if (needle.length === 0) return true;
        const haystack = `${device.name ?? ""} ${device.deviceName ?? ""} ${device.address ?? ""}`.toLowerCase();
        return haystack.includes(needle);
    }

    function closePanel() {
        if (root.closing) return;
        root.closing = true;
    }

    function requestClose() {
        if (root.selectedDevice !== null) {
            root.selectedDeviceAddress = "";
            return;
        }
        if (root.adapterSheetOpen && root.adapter !== null) {
            root.adapterSheetOpen = false;
            return;
        }
        // Stale sheet flags (device vanished, adapter gone) must not eat a key press.
        root.selectedDeviceAddress = "";
        root.adapterSheetOpen = false;
        root.closePanel();
    }

    function showToast(message, isError) {
        root.toast = message;
        root.toastError = isError === true;
        toastTimer.restart();
    }

    function togglePower() {
        if (!root.adapter) return;
        const turningOn = !root.adapter.enabled;
        root.adapter.enabled = turningOn;
        root.showToast(turningOn ? "Bluetooth on" : "Bluetooth off");
    }

    function startScan() {
        if (root.isScanning || !root.enabled) return;
        scanProc.running = true;
    }

    function toggleDevice(device) {
        if (!device || root.busyAddress.length > 0) return;
        root.busyAddress = device.address;
        root.busyAction = device.connected ? "disconnect"
            : (device.paired || device.bonded) ? "connect" : "pair";
        root.busyDeviceName = device.name || device.deviceName || device.address;
        root.lastError = "";
        root.lastErrorAddress = "";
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

    PanelNavigation {
        id: navigation
        list: deviceList
        searchField: searchField
        modalOpen: root.selectedDevice !== null || root.adapterSheetOpen

        onActivated: index => {
            const device = root.listDevices[index];
            if (device) root.toggleDevice(device);
        }
        onCloseRequested: root.requestClose()
        onModalDismissRequested: root.requestClose()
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
            navigation.clamp();
            keyCatcher.forceActiveFocus();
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
        onTriggered: {
            if (root.busyAddress.length === 0) return;
            const message = `Couldn't ${root.busyAction} ${root.busyDeviceName}`;
            root.lastError = message;
            root.lastErrorAddress = root.busyAddress;
            root.busyAddress = "";
            root.showToast(message, true);
        }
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
                if (root.lastErrorAddress === modelData.address) {
                    root.lastError = "";
                    root.lastErrorAddress = "";
                }
                root.showToast(modelData.connected
                    ? `${modelData.name || "Device"} connected`
                    : `${modelData.name || "Device"} disconnected`);
            }

            function onPairedChanged() {
                if (!modelData.paired) return;
                if (!modelData.connected) {
                    root.busyAddress = modelData.address;
                    root.busyAction = "connect";
                    root.busyDeviceName = modelData.name || modelData.deviceName || modelData.address;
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
                    icon: "radar"
                    label: root.isScanning ? "Scanning for devices" : "Scan for devices"
                    variant: root.isScanning ? "tonal" : "standard"
                    enabled: root.adapter !== null && root.enabled
                    onClicked: root.startScan()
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

                M3SearchField {
                    id: searchField
                    Layout.fillWidth: true
                    placeholder: "Search devices"
                    containerColor: Appearance.m3colors.m3surfaceContainerLow
                    keyHandler: event => navigation.handleKey(event)
                    onTextChanged: root.query = text
                }

                M3LoadingIndicator {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.isScanning
                    size: 28
                    running: root.isScanning
                    label: "Scanning for Bluetooth devices"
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
                    color: Appearance.m3colors.m3surfaceContainer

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
                                selected: navigation.selectedIndex === deviceWrapper.index
                                busy: root.busyAddress === deviceWrapper.modelData.address
                                onHovered: (sceneX, sceneY) => navigation.hover(deviceWrapper.index, sceneX, sceneY)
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
                    width: Math.min(implicitWidth, root.toastTextMaxWidth)
                    elide: Text.ElideRight
                    text: root.toast
                    font.pixelSize: 12
                    font.weight: 600
                    color: Appearance.m3colors.m3inverseOnSurface
                }
            }
        }

        Item {
            id: keyCatcher
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (navigation.handleKey(event)) event.accepted = true;
            }
        }
    }

    // Sheets live above the panel surface so their content-sized dialogs are
    // never clipped by the list panel height.
    BluetoothDeviceSheet {
        anchors.fill: parent
        z: 30
        device: root.selectedDevice
        busy: root.busyAddress === root.selectedDeviceAddress
        error: root.selectedDeviceAddress === root.lastErrorAddress ? root.lastError : ""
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
        z: 30
        adapter: root.adapter
        open: root.adapterSheetOpen
        onCloseRequested: root.adapterSheetOpen = false
    }
}
