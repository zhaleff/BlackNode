import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * WiFi panel: connection hero, searchable network list and inline actions.
 * Passwords and advanced settings open as sheets. NetworkManager stays the
 * source of truth through the WiFi helper.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property bool scanning: false
    property string toast: ""
    property string query: ""
    property int filterIndex: 0 // 0 all, 1 saved, 2 open
    property string passwordSsid: ""
    property string passwordError: ""
    property string busySsid: ""
    property string detailsConnection: ""
    property string detailsBusyKey: ""
    property string detailsError: ""

    readonly property var activeNetwork: Wifi.activeNetwork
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

    function showToast(message) {
        root.toast = message;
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
            root.showToast("Another action is running");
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
                    root.showToast("Connection failed");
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
                root.showToast(exitCode === 0 ? "Disconnected" : "Could not disconnect");
            } else if (action === "toggle") {
                root.showToast(Wifi.enabled ? "WiFi off" : "WiFi on");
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
                title: "WiFi"
                subtitle: Wifi.ok
                    ? `${Wifi.enabled ? "On" : "Off"} · ${Wifi.activeSsid.length > 0 ? Wifi.activeSsid : "not connected"}`
                    : "Not reachable"
                icon: Wifi.enabled ? "wifi" : "wifi_off"
                iconPoints: 6
                iconContainer: Wifi.enabled
                    ? Appearance.m3colors.m3primaryContainer
                    : Appearance.m3colors.m3surfaceContainerHighest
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
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close WiFi"
                    onClicked: root.closePanel()
                }
            }

            M3Card {
                Layout.fillWidth: true
                visible: Wifi.ok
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
                            points: 7
                            color: Wifi.activeSsid.length > 0
                                ? Appearance.m3colors.m3primaryContainer
                                : Appearance.m3colors.m3surfaceContainerHighest

                            Behavior on color {
                                ColorAnimation { duration: 280 }
                            }

                            SequentialAnimation on scale {
                                running: root.scanning
                                loops: Animation.Infinite
                                NumberAnimation { to: 1.08; duration: 700; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                                onRunningChanged: if (!running) parent.scale = 1
                            }
                        }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: Wifi.enabled ? "wifi" : "wifi_off"
                            iconSize: 25
                            color: Wifi.activeSsid.length > 0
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
                            text: Wifi.activeSsid.length > 0
                                ? Wifi.activeSsid
                                : Wifi.enabled ? "Not connected" : "WiFi is off"
                            font.pixelSize: 18
                            font.weight: 700
                            elide: Text.ElideRight
                            color: Appearance.m3colors.m3onSurface
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            M3CountChip {
                                visible: Wifi.ip.length > 0
                                icon: "lan"
                                text: Wifi.ip
                            }

                            M3CountChip {
                                visible: root.activeNetwork !== null && (root.activeNetwork.signal ?? -1) >= 0
                                icon: "wifi"
                                text: `${root.activeNetwork?.signal ?? 0}%`
                            }

                            M3CountChip {
                                visible: String(root.activeNetwork?.band ?? "").length > 0
                                text: root.activeNetwork?.band ?? ""
                            }

                            M3CountChip {
                                visible: String(root.activeNetwork?.security ?? "").length > 0
                                icon: "lock"
                                text: root.activeNetwork?.security ?? ""
                            }

                            Item { Layout.fillWidth: true }
                        }
                    }

                    M3IconButton {
                        Layout.alignment: Qt.AlignVCenter
                        visible: Wifi.activeSsid.length > 0
                        implicitWidth: 36
                        implicitHeight: 36
                        iconSize: 18
                        icon: "settings"
                        label: "Network settings"
                        onClicked: root.openDetails(Wifi.activeSsid)
                    }

                    M3Button {
                        Layout.alignment: Qt.AlignVCenter
                        visible: Wifi.activeSsid.length > 0
                        label: "Disconnect"
                        icon: "link_off"
                        variant: "tonal"
                        buttonHeight: 36
                        iconSize: 15
                        labelSize: 11
                        onClicked: {
                            if (Wifi.disconnect()) root.showToast("Disconnecting");
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: Wifi.ok
                spacing: 8

                M3SearchField {
                    Layout.fillWidth: true
                    placeholder: "Search networks"
                    onTextChanged: root.query = text
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "radar"
                    label: "Scan for networks"
                    enabled: !root.scanning
                    onClicked: root.scanNow()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: Wifi.ok
                spacing: 6

                M3FilterChip {
                    label: "All"
                    selected: root.filterIndex === 0
                    onClicked: root.filterIndex = 0
                }

                M3FilterChip {
                    label: "Saved"
                    selected: root.filterIndex === 1
                    onClicked: root.filterIndex = 1
                }

                M3FilterChip {
                    label: "Open"
                    selected: root.filterIndex === 2
                    onClicked: root.filterIndex = 2
                }

                Item { Layout.fillWidth: true }

                M3LoadingIndicator {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.scanning
                    contained: false
                    size: 22
                    running: root.scanning
                    label: "Scanning for WiFi networks"
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(120, Math.min(networkList.contentHeight, 300))
                visible: Wifi.ok

                ListView {
                    id: networkList
                    anchors.fill: parent
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.filteredNetworks
                    PanelWheelHandler { flickable: networkList }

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

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - 24
                    visible: networkList.count === 0
                    spacing: 4

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.length > 0
                            ? "No matches"
                            : root.filterIndex === 1 ? "No saved networks" : "No networks found"
                        font.pixelSize: 12
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: root.scanning ? "Looking around..." : "Press the scan icon to refresh the list."
                        font.pixelSize: 10
                        color: Appearance.m3colors.m3onSurfaceVariant
                        opacity: 0.7
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(220, errorColumn.implicitHeight + 32)
                visible: !Wifi.ok
                radius: 24
                color: Appearance.m3colors.m3surfaceContainerHigh

                ColumnLayout {
                    id: errorColumn
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 40, 420)
                    spacing: 8

                    M3CookieBadge {
                        Layout.alignment: Qt.AlignHCenter
                        size: 56
                        points: 7
                        icon: "wifi_off"
                        containerColor: Appearance.m3colors.m3errorContainer
                        iconColor: Appearance.m3colors.m3onErrorContainer
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "WiFi is not reachable"
                        font.pixelSize: 15
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: Wifi.error.length > 0 ? Wifi.error : "NetworkManager is not responding"
                        font.pixelSize: 11
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    M3Button {
                        Layout.alignment: Qt.AlignHCenter
                        label: "Retry"
                        icon: "refresh"
                        variant: "tonal"
                        buttonHeight: 34
                        iconSize: 15
                        labelSize: 11
                        onClicked: Wifi.refresh()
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
