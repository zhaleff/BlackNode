import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One Bluetooth device: expressive cookie, live state, battery and actions.
ExpressiveListItem {
    id: row

    required property var device

    property bool busy: false
    property bool showDetails: true

    signal toggleRequested()
    signal detailsRequested()

    interactive: true
    padding: 12

    readonly property bool connected: row.device.connected === true
    readonly property bool paired: row.device.paired === true || row.device.bonded === true
    readonly property bool pairing: row.device.pairing === true || row.busy
    readonly property int batteryLevel: row.device.batteryAvailable === true
        ? Math.round(row.device.battery * 100)
        : -1
    readonly property color foreground: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurface
    readonly property color secondaryForeground: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurfaceVariant
    readonly property color accent: {
        if (row.selected) return Appearance.m3colors.m3onSecondaryContainer;
        if (row.connected) return Appearance.m3colors.m3primary;
        if (row.paired) return Appearance.m3colors.m3onSurfaceVariant;
        return Appearance.m3colors.m3tertiary;
    }
    readonly property string stateLabel: {
        if (row.pairing) return "Pairing...";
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
    readonly property string name: row.device.name || row.device.deviceName || row.device.address

    onConnectedChanged: {
        cookie.scale = 1.14;
        pop.start();
    }

    onClicked: row.toggleRequested()

    SpringAnimation {
        id: pop
        target: cookie
        property: "scale"
        to: 1
        spring: 3.4
        damping: 0.5
    }

    RowLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 10

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 38
            implicitHeight: 38

            CookieShape {
                id: cookie
                anchors.fill: parent
                points: 4
                color: Appearance.withAlpha(row.accent, 0.18)

                Behavior on color {
                    ColorAnimation { duration: 280; easing.type: Easing.OutCubic }
                }

                NumberAnimation on rotation {
                    running: row.connected
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 9000
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: row.deviceIcon
                iconSize: 19
                color: row.accent

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            Rectangle {
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                    margins: 3
                }
                width: 9
                height: 9
                radius: 4.5
                color: row.connected
                    ? Appearance.m3colors.m3primary
                    : Appearance.m3colors.m3outlineVariant

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }

                SequentialAnimation on opacity {
                    running: row.connected
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.35; duration: 850; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 850; easing.type: Easing.InOutSine }
                    onRunningChanged: if (!running) parent.opacity = 1
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: row.name
                font.pixelSize: 13
                font.weight: 600
                elide: Text.ElideRight
                color: row.foreground

                Behavior on color {
                    ColorAnimation { duration: 240 }
                }
            }

            RowLayout {
                spacing: 6

                StyledText {
                    text: row.stateLabel
                    font.pixelSize: 11
                    font.weight: 600
                    color: row.accent

                    Behavior on color {
                        ColorAnimation { duration: 260 }
                    }
                }

                StyledText {
                    text: `· ${String(row.device.address ?? "").replace(/:/g, "").slice(-6).toUpperCase()}`
                    font.pixelSize: 10
                    color: row.secondaryForeground
                    opacity: 0.7
                }

                M3CountChip {
                    visible: row.batteryLevel >= 0
                    icon: row.batteryLevel > 80 ? "battery_full"
                        : row.batteryLevel > 40 ? "battery_4_bar" : "battery_2_bar"
                    text: `${row.batteryLevel}%`
                    containerColor: Appearance.withAlpha(row.accent, 0.14)
                    contentColor: row.accent
                }
            }
        }

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 34
            implicitHeight: 34

            M3IconButton {
                anchors.fill: parent
                visible: !row.pairing
                implicitWidth: 34
                implicitHeight: 34
                iconSize: 18
                icon: row.connected ? "link_off" : row.paired ? "link" : "add_link"
                label: row.connected ? "Disconnect device"
                    : row.paired ? "Connect device" : "Pair device"
                opacity: hovered || row.selected ? 1 : 0.55
                onClicked: row.toggleRequested()

                Behavior on opacity {
                    NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                }
            }

            M3LoadingIndicator {
                anchors.centerIn: parent
                visible: row.pairing
                contained: true
                size: 30
                running: row.pairing
                label: "Working on Bluetooth device"
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            visible: row.showDetails
            implicitWidth: 30
            implicitHeight: 30
            iconSize: 16
            icon: "settings"
            label: "Device settings"
            opacity: hovered || row.selected ? 1 : 0.5
            onClicked: row.detailsRequested()

            Behavior on opacity {
                NumberAnimation { duration: 140 }
            }
        }
    }
}
