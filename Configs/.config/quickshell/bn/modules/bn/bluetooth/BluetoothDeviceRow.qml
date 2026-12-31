import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One Bluetooth device as a separated expressive row: tonal cookie with a live
// connection pip, state + address, battery pill, and trailing settings / connect.
ExpressiveListItem {
    id: row

    required property var device

    property bool busy: false
    property bool showDetails: true

    signal toggleRequested()
    signal detailsRequested()

    interactive: true
    padding: 14
    outerRadius: 16
    innerRadius: 4
    hoverRadius: 14

    readonly property bool connected: row.device.connected === true
    readonly property bool paired: row.device.paired === true || row.device.bonded === true
    readonly property bool bluezPairing: row.device.pairing === true
    readonly property bool pairing: row.bluezPairing || row.busy
    readonly property int batteryLevel: row.device.batteryAvailable === true
        ? Math.round(row.device.battery * 100)
        : -1
    readonly property bool available: !row.connected && !row.paired && !row.pairing
    readonly property color stateColor: {
        if (row.pairing) return Appearance.m3colors.m3primary;
        if (row.connected) return Appearance.m3colors.m3primary;
        if (row.paired) return Appearance.m3colors.m3tertiary;
        return Appearance.m3colors.m3onSurfaceVariant;
    }
    readonly property color foreground: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurface
    readonly property color secondaryForeground: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurfaceVariant
    readonly property color accent: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : row.stateColor
    readonly property string stateLabel: {
        if (row.bluezPairing) return "Pairing…";
        if (row.busy) return row.connected ? "Disconnecting…"
            : row.paired ? "Connecting…" : "Pairing…";
        if (row.connected) return "Connected";
        if (row.paired) return "Paired";
        return "Available";
    }
    readonly property string deviceIcon: {
        const icon = String(row.device.icon ?? "").toLowerCase();
        if (icon.includes("headset") || icon.includes("headphone") || icon.includes("audio")) return "headphones";
        if (icon.includes("mouse")) return "mouse";
        if (icon.includes("keyboard")) return "keyboard";
        if (icon.includes("phone")) return "smartphone";
        if (icon.includes("computer")) return "computer";
        if (icon.includes("speaker")) return "speaker";
        if (icon.includes("game")) return "sports_esports";
        return "bluetooth";
    }
    readonly property string batteryIcon: row.batteryLevel > 80
        ? "battery_full"
        : row.batteryLevel > 40 ? "battery_4_bar" : "battery_2_bar"
    readonly property string name: row.device.name || row.device.deviceName || row.device.address
    readonly property string shortAddress: String(row.device.address ?? "")
        .replace(/:/g, "").slice(-6).toUpperCase()

    onConnectedChanged: {
        orb.scale = 1.14;
        glyph.scale = 0.8;
        pop.restart();
    }

    onClicked: row.toggleRequested()

    ParallelAnimation {
        id: pop
        SpringAnimation {
            target: orb
            property: "scale"
            to: 1
            spring: 3.2
            damping: 0.44
        }
        SpringAnimation {
            target: glyph
            property: "scale"
            to: 1
            spring: 3.8
            damping: 0.5
        }
    }

    RowLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 12

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 44
            implicitHeight: 44

            CookieShape {
                id: orb
                anchors.fill: parent
                points: 4
                color: Appearance.withAlpha(row.stateColor, row.selected ? 0.34 : 0.22)

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }

                NumberAnimation on rotation {
                    running: row.connected
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 12000
                    easing.type: Easing.Linear
                }
            }

            MaterialSymbol {
                id: glyph
                anchors.centerIn: parent
                text: row.deviceIcon
                iconSize: 22
                fill: row.connected ? 1 : 0
                color: row.accent

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            Rectangle {
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                    rightMargin: 0
                    bottomMargin: 0
                }
                implicitWidth: 12
                implicitHeight: 12
                radius: 6
                color: row.available ? Appearance.m3colors.m3outline : row.accent
                border.width: 2
                border.color: row.selected
                    ? Appearance.m3colors.m3secondaryContainer
                    : Appearance.m3colors.m3surfaceContainerHigh

                Behavior on color {
                    ColorAnimation { duration: 240 }
                }
                Behavior on border.color {
                    ColorAnimation { duration: 180 }
                }

                SequentialAnimation on opacity {
                    running: row.connected
                    loops: Animation.Infinite
                    NumberAnimation {
                        to: 0.4
                        duration: 850
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 1
                        duration: 850
                        easing.type: Easing.InOutSine
                    }
                    onRunningChanged: if (!running) parent.opacity = 1
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            StyledText {
                Layout.fillWidth: true
                text: row.name
                font.pixelSize: 14
                font.weight: 600
                elide: Text.ElideRight
                color: row.foreground

                Behavior on color {
                    ColorAnimation { duration: 180 }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 5

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 7
                    implicitHeight: 7
                    radius: 3.5
                    color: row.selected ? row.foreground : row.stateColor

                    Behavior on color {
                        ColorAnimation { duration: 220 }
                    }
                }

                StyledText {
                    text: row.stateLabel
                    font.pixelSize: 11
                    font.weight: 600
                    color: row.accent

                    Behavior on color {
                        ColorAnimation { duration: 180 }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: row.shortAddress.length > 0
                    text: `· ${row.shortAddress}`
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    color: row.secondaryForeground
                    opacity: 0.8
                }

                Item { Layout.fillWidth: true }
            }

            Rectangle {
                visible: row.batteryLevel >= 0 && !row.pairing
                implicitWidth: batteryRow.implicitWidth + 16
                implicitHeight: 22
                radius: 11
                color: Appearance.withAlpha(row.selected ? row.foreground : row.stateColor, 0.14)

                Row {
                    id: batteryRow
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.batteryIcon
                        iconSize: 14
                        fill: 1
                        color: row.accent
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${row.batteryLevel}%`
                        font.pixelSize: 10
                        font.weight: 700
                        color: row.accent
                    }
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            M3IconButton {
                visible: row.showDetails && !row.pairing
                implicitWidth: 38
                implicitHeight: 38
                iconSize: 19
                icon: "settings"
                label: "Device settings"
                variant: "standard"
                foregroundColor: row.secondaryForeground
                onClicked: row.detailsRequested()
            }

            M3IconButton {
                visible: !row.pairing
                implicitWidth: 38
                implicitHeight: 38
                iconSize: 19
                icon: row.connected ? "link_off" : row.paired ? "link" : "add_link"
                label: row.connected ? "Disconnect device"
                    : row.paired ? "Connect device" : "Pair device"
                variant: row.connected ? "standard" : "tonal"
                foregroundColor: row.connected
                    ? row.accent
                    : row.selected ? Appearance.m3colors.m3onSecondaryContainer : "transparent"
                onClicked: row.toggleRequested()
            }

            M3LoadingIndicator {
                visible: row.pairing
                contained: true
                size: 36
                running: row.pairing
                label: "Working on Bluetooth device"
            }
        }
    }
}
