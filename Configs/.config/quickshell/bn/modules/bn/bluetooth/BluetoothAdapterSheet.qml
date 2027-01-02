import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Adapter-level BlueZ settings (discoverable / pairable).
Item {
    id: root

    property var adapter: null
    property bool open: false

    signal closeRequested()

    readonly property bool active: root.open && root.adapter !== null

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
        width: Math.min(parent.width - 48, 440)
        height: Math.min(parent.height - 48, settingsColumn.implicitHeight + 32)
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
            id: settingsColumn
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
                    icon: "tune"
                    containerColor: Appearance.m3colors.m3primaryContainer
                    iconColor: Appearance.m3colors.m3onPrimaryContainer
                }

                StyledText {
                    Layout.fillWidth: true
                    text: "Adapter settings"
                    font.pixelSize: 16
                    font.weight: 700
                    color: Appearance.m3colors.m3onSurface
                }

                M3CountChip {
                    text: String(root.adapter?.name ?? "")
                }

                M3IconButton {
                    implicitWidth: 34
                    implicitHeight: 34
                    iconSize: 18
                    icon: "close"
                    label: "Close adapter settings"
                    onClicked: root.closeRequested()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                ExpressiveListItem {
                    Layout.fillWidth: true
                    index: 0
                    count: 2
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
                            text: "Discoverable"
                            font.pixelSize: 12
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurface
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: "Other devices can see this computer."
                            font.pixelSize: 10
                            wrapMode: Text.Wrap
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    M3FilterChip {
                        Layout.alignment: Qt.AlignVCenter
                        label: (root.adapter?.discoverable ?? false) ? "On" : "Off"
                        selected: root.adapter?.discoverable ?? false
                        onClicked: {
                            if (root.adapter) root.adapter.discoverable = !root.adapter.discoverable;
                        }
                    }
                }
                }

            ExpressiveListItem {
                Layout.fillWidth: true
                index: 1
                count: 2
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
                            text: "Pairable"
                            font.pixelSize: 12
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurface
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: "Allow new devices to pair."
                            font.pixelSize: 10
                            wrapMode: Text.Wrap
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    M3FilterChip {
                        Layout.alignment: Qt.AlignVCenter
                        label: (root.adapter?.pairable ?? false) ? "On" : "Off"
                        selected: root.adapter?.pairable ?? false
                        onClicked: {
                            if (root.adapter) root.adapter.pairable = !root.adapter.pairable;
                        }
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                Layout.topMargin: 2
                text: "Changes apply immediately through BlueZ."
                font.pixelSize: 10
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: 0.7
            }
            }
        }
    }
}
