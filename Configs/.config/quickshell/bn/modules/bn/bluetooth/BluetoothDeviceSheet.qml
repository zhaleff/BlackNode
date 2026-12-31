import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Per-device sheet: live state, battery, actions and BlueZ settings.
Item {
    id: root

    property var device: null
    property bool busy: false
    property string error: ""

    signal closeRequested()
    signal toggleRequested()
    signal forgetRequested()

    readonly property bool active: root.device !== null
    readonly property bool connected: root.device?.connected ?? false
    readonly property bool paired: root.device
        ? (root.device.paired || root.device.bonded) : false
    readonly property int batteryLevel: root.device?.batteryAvailable
        ? Math.round(root.device.battery * 100) : -1
    readonly property string name: root.device
        ? (root.device.name || root.device.deviceName || root.device.address) : ""
    readonly property string deviceIcon: {
        const icon = String(root.device?.icon ?? "").toLowerCase();
        if (icon.includes("headset") || icon.includes("headphone") || icon.includes("audio")) return "headphones";
        if (icon.includes("mouse")) return "mouse";
        if (icon.includes("keyboard")) return "keyboard";
        if (icon.includes("phone")) return "smartphone";
        if (icon.includes("computer")) return "computer";
        if (icon.includes("speaker")) return "speaker";
        if (icon.includes("game")) return "sports_esports";
        return "bluetooth";
    }

    property string forgetPending: ""

    onDeviceChanged: root.forgetPending = ""

    Timer {
        id: forgetTimer
        interval: 3200
        onTriggered: root.forgetPending = ""
    }

    visible: opacity > 0
    opacity: root.active ? 1 : 0

    Behavior on opacity {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.withAlpha(Appearance.m3colors.m3scrim, 0.45)

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    Rectangle {
        id: sheet
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 480)
        height: Math.min(parent.height - 48, sheetColumn.implicitHeight + 32)
        radius: 28
        color: Appearance.m3colors.m3surfaceContainerHigh
        clip: true
        scale: root.active ? 1 : 0.94

        Behavior on height {
            NumberAnimation {
                duration: 220
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }

        Behavior on scale {
            SpringAnimation { spring: 4; damping: 0.62 }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        ColumnLayout {
            id: sheetColumn
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 16
            }
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                M3CookieBadge {
                    size: 32
                    points: 4
                    icon: root.deviceIcon
                    containerColor: root.connected
                        ? Appearance.m3colors.m3primaryContainer
                        : Appearance.m3colors.m3surfaceContainerHighest
                    iconColor: root.connected
                        ? Appearance.m3colors.m3onPrimaryContainer
                        : Appearance.m3colors.m3onSurfaceVariant
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.name
                    font.pixelSize: 16
                    font.weight: 700
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurface
                }

                M3CountChip {
                    icon: root.connected ? "link" : "bluetooth"
                    text: root.connected ? "Connected" : root.paired ? "Paired" : "Available"
                }

                M3LoadingIndicator {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.busy
                    contained: true
                    size: 28
                    running: root.busy
                    label: "Working on Bluetooth device"
                }

                M3IconButton {
                    implicitWidth: 34
                    implicitHeight: 34
                    iconSize: 18
                    icon: "close"
                    label: "Close device settings"
                    onClicked: root.closeRequested()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.35)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                M3CountChip {
                    icon: "tag"
                    text: String(root.device?.address ?? "").slice(0, 17)
                }

                M3CountChip {
                    visible: root.batteryLevel >= 0
                    icon: root.batteryLevel > 80 ? "battery_full"
                        : root.batteryLevel > 40 ? "battery_4_bar" : "battery_2_bar"
                    text: `${root.batteryLevel}%`
                }

                Item { Layout.fillWidth: true }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: 8

                M3Button {
                    label: root.connected ? "Disconnect" : root.paired ? "Connect" : "Pair"
                    icon: root.connected ? "link_off" : root.paired ? "link" : "add_link"
                    variant: "tonal"
                    buttonHeight: 34
                    iconSize: 15
                    labelSize: 11
                    enabled: !root.busy
                    onClicked: root.toggleRequested()
                }

                M3Button {
                    label: root.forgetPending.length > 0 ? "Confirm forget" : "Forget"
                    icon: root.forgetPending.length > 0 ? "check" : "delete"
                    variant: "outlined"
                    destructive: true
                    buttonHeight: 34
                    iconSize: 15
                    labelSize: 11
                    enabled: root.paired && !root.connected && !root.busy
                    onClicked: {
                        if (root.forgetPending.length > 0) {
                            root.forgetPending = "";
                            root.forgetRequested();
                        } else {
                            root.forgetPending = "forget";
                            forgetTimer.restart();
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 6

                MaterialSymbol {
                    text: "tune"
                    iconSize: 14
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                StyledText {
                    text: "BlueZ settings"
                    font.pixelSize: 11
                    font.weight: 700
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.3)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                ExpressiveListItem {
                    Layout.fillWidth: true
                    index: 0
                    count: 3
                    interactive: false
                    containerColor: Appearance.m3colors.m3surfaceContainerHighest
                    padding: 12

                RowLayout {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                    }
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            text: "Trusted"
                            font.pixelSize: 12
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurface
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: "Reconnect without asking again."
                            font.pixelSize: 10
                            wrapMode: Text.Wrap
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    M3FilterChip {
                        Layout.alignment: Qt.AlignVCenter
                        label: (root.device?.trusted ?? false) ? "On" : "Off"
                        selected: root.device?.trusted ?? false
                        onClicked: {
                            if (root.device) root.device.trusted = !root.device.trusted;
                        }
                    }
                }
                }

            ExpressiveListItem {
                Layout.fillWidth: true
                index: 1
                count: 3
                interactive: false
                containerColor: Appearance.m3colors.m3surfaceContainerHighest
                padding: 12

                RowLayout {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                    }
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            text: "Blocked"
                            font.pixelSize: 12
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurface
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: "Refuse connections from this device."
                            font.pixelSize: 10
                            wrapMode: Text.Wrap
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    M3FilterChip {
                        Layout.alignment: Qt.AlignVCenter
                        label: (root.device?.blocked ?? false) ? "On" : "Off"
                        selected: root.device?.blocked ?? false
                        onClicked: {
                            if (root.device) root.device.blocked = !root.device.blocked;
                        }
                    }
                }
            }

            ExpressiveListItem {
                Layout.fillWidth: true
                index: 2
                count: 3
                interactive: false
                containerColor: Appearance.m3colors.m3surfaceContainerHighest
                padding: 12

                RowLayout {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                    }
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            text: "Wake allowed"
                            font.pixelSize: 12
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurface
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: "Let this device wake the computer."
                            font.pixelSize: 10
                            wrapMode: Text.Wrap
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    M3FilterChip {
                        Layout.alignment: Qt.AlignVCenter
                        label: (root.device?.wakeAllowed ?? false) ? "On" : "Off"
                        selected: root.device?.wakeAllowed ?? false
                        onClicked: {
                            if (root.device) root.device.wakeAllowed = !root.device.wakeAllowed;
                        }
                    }
                }
            }
            }

            StyledText {
                Layout.fillWidth: true
                visible: root.error.length > 0
                text: root.error
                font.pixelSize: 10
                wrapMode: Text.Wrap
                color: Appearance.m3colors.m3error
            }
        }
    }
}
