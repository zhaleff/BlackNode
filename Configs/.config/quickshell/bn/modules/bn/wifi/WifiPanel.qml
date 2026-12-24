import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * WiFi panel: single M3E header, search + filters and separated
 * network rows. Passwords and network details stay in their sheets.
 * NetworkManager stays the source of truth through the WiFi helper.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property bool scanning: false
    property string toast: ""
    property bool toastError: false
    property string query: ""
    property int filterIndex: 0 // 0 all, 1 saved, 2 open
    property string passwordSsid: ""
    property string passwordError: ""
    property string busySsid: ""
    property string detailsConnection: ""
    property string detailsBusyKey: ""
    property string detailsError: ""

    readonly property var activeNetwork: Wifi.activeNetwork
    readonly property bool listsAvailable: Wifi.ok && Wifi.enabled
    readonly property var mergedNetworks: {
        const list = Wifi.networks.slice();
        for (const name of Wifi.saved) {
            if (!list.some(network => network.ssid === name)) {
                list.push({
                    ssid: name, signal: -1, security: "", secure: false,
                    saved: true, active: name === Wifi.activeSsid, band: ""
                });
            }
        }
        return list.sort((a, b) =>
            (b.active ? 1 : 0) - (a.active ? 1 : 0)
            || (b.saved ? 1 : 0) - (a.saved ? 1 : 0)
            || (b.signal ?? -1) - (a.signal ?? -1));
    }
    readonly property var filteredNetworks: {
        const needle = root.query.trim().toLowerCase();
        return root.mergedNetworks.filter(network => {
            if (root.filterIndex === 1 && !network.saved) return false;
            if (root.filterIndex === 2 && network.secure) return false;
            if (needle.length > 0 && !String(network.ssid).toLowerCase().includes(needle)) return false;
            return true;
        });
    }

    readonly property real maxSurfaceHeight: Math.max(360, root.height - 96)
    readonly property real maxListHeight: Math.max(96,
        root.maxSurfaceHeight
        - 48
        - headerRow.implicitHeight
        - 10
        - searchRow.implicitHeight
        - 10
        - filterRow.implicitHeight
        - 10
        - 40) // room for the snackbar slot
    readonly property real listAreaHeight: {
        if (!root.listsAvailable) return 0;
        if (networkList.count === 0) return emptyState.implicitHeight;
        return Math.max(76, Math.min(networkList.contentHeight, root.maxListHeight));
    }

    function closePanel() {
        if (root.closing) return;
        root.closing = true;
    }

    function requestClose() {
        if (root.passwordSsid !== "" || root.detailsConnection !== "") {
            root.passwordSsid = "";
            root.detailsConnection = "";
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
        if (Wifi.toggle()) root.showToast(Wifi.enabled ? "Turning WiFi off" : "Turning WiFi on");
    }

    function scanNow() {
        root.scanning = true;
        scanTimer.restart();
        Wifi.scan();
    }

    function connectNetwork(ssid, password) {
        if (!Wifi.connectNetwork(ssid, password)) {
            root.showToast("Another action is running", true);
            return;
        }
        root.busySsid = ssid;
        root.passwordError = "";
    }

    function requestConnect(network) {
        if (!network) return;
        if (network.active) {
            if (Wifi.disconnect()) root.showToast("Disconnecting");
            return;
        }
        if (network.saved || !network.secure) {
            root.connectNetwork(network.ssid, "");
            return;
        }
        root.passwordSsid = network.ssid;
        root.passwordError = "";
    }

    function openDetails(name) {
        Wifi.details = {};
        root.detailsConnection = name;
        root.detailsError = "";
        root.detailsBusyKey = "";
        Wifi.loadDetails(name);
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:wifi"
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
        Wifi.refresh();
    }

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: root.ready = true
    }

    Timer {
        interval: Wifi.pollInterval
        running: root.ready && !root.closing
        repeat: true
        onTriggered: Wifi.refresh()
    }

    Timer {
        id: toastTimer
        interval: 2200
        onTriggered: root.toast = ""
    }

    Timer {
        id: scanTimer
        interval: 4000
        onTriggered: {
            root.scanning = false;
            Wifi.refresh();
        }
    }

    Connections {
        target: Wifi

        function onActionFinished(action, exitCode, message) {
            if (action.startsWith("connect:")) {
                const ssid = action.slice("connect:".length);
                root.busySsid = "";
                if (exitCode === 0) {
                    root.passwordSsid = "";
                    root.showToast(`Connected to ${ssid}`);
                } else {
                    root.passwordError = message.length > 0 ? message : "Could not connect";
                    root.showToast("Connection failed", true);
                }
            } else if (action.startsWith("option:")) {
                root.detailsBusyKey = "";
                if (exitCode === 0) {
                    Wifi.loadDetails(root.detailsConnection);
                    root.showToast("Setting applied");
                } else {
                    root.detailsError = message.length > 0 ? message : "Could not apply the setting";
                }
            } else if (action.startsWith("forget:")) {
                root.detailsBusyKey = "";
                if (exitCode === 0) {
                    root.detailsConnection = "";
                    root.showToast("Network forgotten");
                } else {
                    root.detailsError = message.length > 0 ? message : "Could not forget the network";
                }
            } else if (action === "disconnect") {
                root.showToast(exitCode === 0 ? "Disconnected" : "Could not disconnect", exitCode !== 0);
            } else if (action === "toggle") {
                root.showToast(Wifi.enabled ? "WiFi off" : "WiFi on");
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
                title: "WiFi"
                subtitle: Wifi.ok
                    ? `${Wifi.enabled ? "On" : "Off"} · ${Wifi.activeSsid.length > 0 ? Wifi.activeSsid : "not connected"}`
                    : "Not reachable"
                icon: Wifi.enabled ? "wifi" : "wifi_off"
                iconSize: 44
                iconPoints: 6
                titleSize: 22
                iconContainer: Wifi.enabled
                    ? Appearance.m3colors.m3primaryContainer
                    : Appearance.m3colors.m3surfaceContainerHigh
                iconColor: Wifi.enabled
                    ? Appearance.m3colors.m3onPrimaryContainer
                    : Appearance.m3colors.m3onSurfaceVariant

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: Wifi.enabled ? "wifi_off" : "wifi"
                    label: Wifi.enabled ? "Turn WiFi off" : "Turn WiFi on"
                    enabled: Wifi.ok
                    onClicked: root.togglePower()
                }

                M3IconButton {
                    id: scanButton
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: root.scanning ? "progress_activity" : "radar"
                    label: root.scanning ? "Scanning for networks" : "Scan for networks"
                    variant: root.scanning ? "tonal" : "standard"
                    enabled: Wifi.ok && Wifi.enabled
                    onClicked: if (!root.scanning) root.scanNow()

                    NumberAnimation {
                        target: scanButton
                        property: "iconRotation"
                        from: 0
                        to: 360
                        duration: 900
                        loops: Animation.Infinite
                        running: root.scanning
                        onRunningChanged: if (!running) scanButton.iconRotation = 0
                    }
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close WiFi"
                    onClicked: root.closePanel()
                }
            }

            // Search + filters flow straight into the M3E list.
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
                        placeholder: "Search networks"
                        onTextChanged: root.query = text
                    }

                    M3LoadingIndicator {
                        anchors {
                            right: parent.right
                            rightMargin: 10
                            verticalCenter: parent.verticalCenter
                        }
                        visible: root.scanning
                        size: 28
                        running: root.scanning
                        label: "Scanning for WiFi networks"
                    }
                }
            }

            RowLayout {
                id: filterRow
                Layout.fillWidth: true
                visible: root.listsAvailable
                spacing: 8

                M3FilterChip {
                    label: "All"
                    icon: "apps"
                    selected: root.filterIndex === 0
                    onClicked: root.filterIndex = 0
                }

                M3FilterChip {
                    label: "Saved"
                    icon: "bookmark"
                    selected: root.filterIndex === 1
                    onClicked: root.filterIndex = 1
                }

                M3FilterChip {
                    label: "Open"
                    icon: "lock_open"
                    selected: root.filterIndex === 2
                    onClicked: root.filterIndex = 2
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
                        id: networkList
                        anchors.fill: parent
                        clip: true
                        spacing: 2
                        bottomMargin: 16
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.filteredNetworks
                        PanelWheelHandler { flickable: networkList }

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
                            id: networkWrapper
                            required property int index
                            required property var modelData

                            width: ListView.view.width
                            implicitHeight: networkRow.implicitHeight

                            WifiNetworkRow {
                                id: networkRow
                                width: parent.width
                                network: networkWrapper.modelData
                                index: networkWrapper.index
                                count: root.filteredNetworks.length
                                busy: root.busySsid === networkWrapper.modelData.ssid
                                showDetails: networkWrapper.modelData.saved === true
                                    || networkWrapper.modelData.active === true
                                onConnectRequested: root.requestConnect(networkWrapper.modelData)
                                onDetailsRequested: root.openDetails(networkWrapper.modelData.ssid)
                            }
                        }
                    }

                    PanelEmptyState {
                        id: emptyState
                        anchors.fill: parent
                        visible: networkList.count === 0
                        icon: root.query.length > 0 ? "search_off" : "wifi_find"
                        title: root.query.length > 0
                            ? "No matches"
                            : root.filterIndex === 1 ? "No saved networks" : "No networks found"
                        message: root.scanning
                            ? "Looking around for networks nearby…"
                            : "Scan again to refresh the list of networks."
                        actionLabel: root.scanning ? "" : "Scan now"
                        actionIcon: "radar"
                        onActionRequested: root.scanNow()
                    }

                    Rectangle {
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                        }
                        height: 16
                        visible: networkList.count > 0
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 1.0; color: Appearance.m3colors.m3surface }
                        }
                    }
                }

            Item {
                id: toastSlot
                Layout.fillWidth: true
                Layout.preferredHeight: root.toast.length > 0 ? 40 : 0
                visible: root.toast.length > 0
                clip: true

                Rectangle {
                    anchors.centerIn: parent
                    width: toastRow.implicitWidth + 32
                    height: 40
                    radius: 20
                    color: Appearance.m3colors.m3inverseSurface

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
            }
        }

        WifiPasswordSheet {
            anchors.fill: parent
            z: 10
            ssid: root.passwordSsid
            error: root.passwordError
            busy: root.busySsid === root.passwordSsid && root.passwordSsid.length > 0
            onCloseRequested: root.passwordSsid = ""
            onConnectRequested: (ssid, password) => root.connectNetwork(ssid, password)
        }

        WifiDetailsSheet {
            anchors.fill: parent
            z: 10
            connection: root.detailsConnection
            details: Wifi.details
            isCurrent: root.detailsConnection === Wifi.activeSsid
            liveInfo: ({
                ip: Wifi.ip,
                gateway: Wifi.gateway,
                dns: Wifi.dns,
                mac: Wifi.mac
            })
            busyKey: root.detailsBusyKey
            error: root.detailsError
            onCloseRequested: root.detailsConnection = ""
            onOptionRequested: (name, key, value) => {
                if (Wifi.setOption(name, key, value)) root.detailsBusyKey = key;
            }
            onForgetRequested: name => {
                if (Wifi.forget(name)) root.detailsBusyKey = "forget";
            }
        }
    }
}
