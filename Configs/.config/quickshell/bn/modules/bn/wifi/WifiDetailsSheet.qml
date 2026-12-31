import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Advanced settings for one saved or active WiFi connection.
Item {
    id: root

    property string connection: ""
    property var details: ({})
    property var liveInfo: null
    property bool active: connection.length > 0
    property bool isCurrent: false
    property string busyKey: ""
    property string error: ""
    property string forgetPending: ""

    signal closeRequested()
    signal optionRequested(string name, string key, string value)
    signal forgetRequested(string name)

    visible: opacity > 0
    opacity: root.active ? 1 : 0

    Behavior on opacity {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    onConnectionChanged: root.forgetPending = ""

    function setOption(key, value) {
        if (root.busyKey.length > 0) return;
        root.optionRequested(root.connection, key, value);
    }

    function cycleMetered() {
        const value = String(root.details.metered ?? "unknown");
        root.setOption("metered", value === "unknown" ? "no" : value === "no" ? "yes" : "unknown");
    }

    Timer {
        id: forgetTimer
        interval: 3200
        onTriggered: root.forgetPending = ""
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
        width: Math.min(parent.width - 48, 500)
        height: Math.min(parent.height - 48,
            detailsHeader.implicitHeight + 1 + 20 + settingsColumn.implicitHeight + 32)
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
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 10

            RowLayout {
                id: detailsHeader
                Layout.fillWidth: true
                spacing: 8

                M3CookieBadge {
                    size: 32
                    points: 5
                    icon: "tune"
                    containerColor: Appearance.m3colors.m3primaryContainer
                    iconColor: Appearance.m3colors.m3onPrimaryContainer
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.details.name || root.connection
                    font.pixelSize: 16
                    font.weight: 700
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurface
                }

                M3CountChip {
                    visible: root.isCurrent
                    icon: "link"
                    text: "Connected"
                }

                M3LoadingIndicator {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.busyKey.length > 0
                    contained: true
                    size: 28
                    running: root.busyKey.length > 0
                    label: "Applying network setting"
                }

                M3IconButton {
                    implicitWidth: 34
                    implicitHeight: 34
                    iconSize: 18
                    icon: "close"
                    label: "Close network settings"
                    onClicked: root.closeRequested()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.35)
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: settingsColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: settingsColumn
                    width: parent.width
                    spacing: 10

                    RowLayout {
                        spacing: 6

                        MaterialSymbol {
                            text: "settings"
                            iconSize: 14
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }

                        StyledText {
                            text: "Connection"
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

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                text: "Auto-connect"
                                font.pixelSize: 12
                                font.weight: 600
                                color: Appearance.m3colors.m3onSurface
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: "Reconnect when this network is in range."
                                font.pixelSize: 10
                                wrapMode: Text.Wrap
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }
                        }

                        M3FilterChip {
                            Layout.alignment: Qt.AlignVCenter
                            label: (root.details.autoconnect ?? false) ? "On" : "Off"
                            selected: root.details.autoconnect ?? false
                            onClicked: root.setOption("autoconnect",
                                (root.details.autoconnect ?? false) ? "no" : "yes")
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                text: "Metered"
                                font.pixelSize: 12
                                font.weight: 600
                                color: Appearance.m3colors.m3onSurface
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: "Mark the connection as metered."
                                font.pixelSize: 10
                                wrapMode: Text.Wrap
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }
                        }

                        M3FilterChip {
                            Layout.alignment: Qt.AlignVCenter
                            label: {
                                const value = String(root.details.metered ?? "unknown");
                                return value.charAt(0).toUpperCase() + value.slice(1);
                            }
                            selected: String(root.details.metered ?? "unknown") === "yes"
                            onClicked: root.cycleMetered()
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                text: "Priority"
                                font.pixelSize: 12
                                font.weight: 600
                                color: Appearance.m3colors.m3onSurface
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: "Higher wins when several networks are in range."
                                font.pixelSize: 10
                                wrapMode: Text.Wrap
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }
                        }

                        RowLayout {
                            spacing: 2

                            M3IconButton {
                                implicitWidth: 28
                                implicitHeight: 28
                                iconSize: 16
                                icon: "remove"
                                label: "Lower priority"
                                onClicked: root.setOption("priority",
                                    String((root.details.priority ?? 0) - 1))
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignVCenter
                                Layout.minimumWidth: 22
                                horizontalAlignment: Text.AlignHCenter
                                text: root.details.priority ?? 0
                                font.pixelSize: 12
                                font.weight: 700
                                font.family: Appearance.font.family.numbers
                                color: Appearance.m3colors.m3onSurface
                            }

                            M3IconButton {
                                implicitWidth: 28
                                implicitHeight: 28
                                iconSize: 16
                                icon: "add"
                                label: "Raise priority"
                                onClicked: root.setOption("priority",
                                    String((root.details.priority ?? 0) + 1))
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        StyledText {
                            Layout.fillWidth: true
                            text: "Band"
                            font.pixelSize: 12
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurface
                        }

                        M3FilterChip {
                            label: "Auto"
                            selected: String(root.details.band ?? "").length === 0
                            onClicked: root.setOption("band", "")
                        }

                        M3FilterChip {
                            label: "2.4"
                            selected: String(root.details.band ?? "") === "bg"
                            onClicked: root.setOption("band", "bg")
                        }

                        M3FilterChip {
                            label: "5"
                            selected: String(root.details.band ?? "") === "a"
                            onClicked: root.setOption("band", "a")
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        StyledText {
                            Layout.fillWidth: true
                            text: "MAC address"
                            font.pixelSize: 12
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurface
                        }

                        M3FilterChip {
                            label: "Hardware"
                            selected: String(root.details.mac ?? "").length === 0
                            onClicked: root.setOption("mac", "")
                        }

                        M3FilterChip {
                            label: "Stable"
                            selected: String(root.details.mac ?? "") === "stable"
                            onClicked: root.setOption("mac", "stable")
                        }

                        M3FilterChip {
                            label: "Random"
                            selected: String(root.details.mac ?? "") === "random"
                            onClicked: root.setOption("mac", "random")
                        }
                    }

                    RowLayout {
                        Layout.topMargin: 2
                        spacing: 6
                        visible: root.isCurrent

                        MaterialSymbol {
                            text: "lan"
                            iconSize: 14
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }

                        StyledText {
                            text: "Address"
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

                    GridLayout {
                        Layout.fillWidth: true
                        visible: root.isCurrent
                        columns: 2
                        columnSpacing: 12
                        rowSpacing: 4

                        Repeater {
                            model: [
                                { label: "IP", value: root.liveInfo?.ip ?? "" },
                                { label: "Gateway", value: root.liveInfo?.gateway ?? "" },
                                { label: "DNS", value: root.liveInfo?.dns ?? "" },
                                { label: "Hardware MAC", value: root.liveInfo?.mac ?? "" }
                            ]

                            delegate: RowLayout {
                                required property var modelData

                                Layout.fillWidth: true
                                spacing: 6

                                StyledText {
                                    text: modelData.label
                                    font.pixelSize: 10
                                    font.weight: 600
                                    color: Appearance.m3colors.m3onSurfaceVariant
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: modelData.value.length > 0 ? modelData.value : "—"
                                    font.pixelSize: 10
                                    font.family: Appearance.font.family.numbers
                                    elide: Text.ElideRight
                                    color: Appearance.m3colors.m3onSurface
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

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 8

                        Item { Layout.fillWidth: true }

                        M3Button {
                            label: root.forgetPending.length > 0 ? "Confirm forget" : "Forget network"
                            icon: root.forgetPending.length > 0 ? "check" : "delete"
                            variant: "outlined"
                            destructive: true
                            buttonHeight: 34
                            iconSize: 15
                            labelSize: 11
                            onClicked: {
                                if (root.forgetPending === root.connection) {
                                    root.forgetPending = "";
                                    root.forgetRequested(root.connection);
                                } else {
                                    root.forgetPending = root.connection;
                                    forgetTimer.restart();
                                }
                            }
                        }
                    }

                    Item { implicitHeight: 4 }
                }
            }
        }
    }
}
