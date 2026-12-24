import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// Details and mount options for one USB partition.
Item {
    id: root

    property var partition: null
    property var disk: null
    property bool busy: false
    property bool mountReadOnly: false

    signal closeRequested()
    signal mountRequested(bool readOnly)
    signal unmountRequested()
    signal ejectRequested()
    signal openRequested()

    readonly property bool active: root.partition !== null
    readonly property bool mounted: root.partition?.mounted === true
    readonly property string title: root.partition
        ? (root.partition.label || root.partition.fstype || root.partition.name) : ""
    readonly property var metadata: root.partition ? [
        { label: "Device", value: String(root.partition.path ?? "") },
        { label: "UUID", value: String(root.partition.uuid ?? "") },
        { label: "Filesystem", value: String(root.partition.fstype ?? "") },
        { label: "Size", value: Usb.formatSize(root.partition.size ?? 0) },
        { label: "Mount point", value: root.mounted ? root.partition.mountpoint : "Not mounted" },
        { label: "Mount options", value: String(root.partition.options ?? "") },
        { label: "Device read-only", value: root.partition.ro === true ? "Yes" : "No" },
        { label: "Disk", value: root.disk ? (root.disk.model || root.disk.path) : "" }
    ] : []

    onPartitionChanged: {
        root.mountReadOnly = false;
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
        height: Math.min(parent.height - 48, contentColumn.implicitHeight + 32)
        radius: 28
        color: Appearance.m3colors.m3surfaceContainerHigh
        scale: root.active ? 1 : 0.94

        Behavior on scale {
            SpringAnimation { spring: 4; damping: 0.62 }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        ColumnLayout {
            id: contentColumn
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
                    points: 5
                    icon: "usb"
                    containerColor: Appearance.m3colors.m3primaryContainer
                    iconColor: Appearance.m3colors.m3onPrimaryContainer
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.title
                    font.pixelSize: 16
                    font.weight: 700
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurface
                }

                M3CountChip {
                    visible: root.mounted
                    icon: "link"
                    text: "Mounted"
                }

                M3LoadingIndicator {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.busy
                    contained: true
                    size: 28
                    running: root.busy
                    label: "Working on USB partition"
                }

                M3IconButton {
                    implicitWidth: 34
                    implicitHeight: 34
                    iconSize: 18
                    icon: "close"
                    label: "Close partition details"
                    onClicked: root.closeRequested()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.35)
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: root.metadata

                    delegate: RowLayout {
                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 8

                        StyledText {
                            Layout.preferredWidth: 110
                            text: modelData.label
                            font.pixelSize: 10
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: String(modelData.value).length > 0 ? modelData.value : "—"
                            font.pixelSize: 10
                            font.family: Appearance.font.family.numbers
                            elide: Text.ElideRight
                            color: Appearance.m3colors.m3onSurface
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.35)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                M3FilterChip {
                    visible: !root.mounted
                    label: root.mountReadOnly ? "Read-only mount" : "Read-write mount"
                    icon: root.mountReadOnly ? "lock" : "lock_open"
                    selected: root.mountReadOnly
                    onClicked: root.mountReadOnly = !root.mountReadOnly
                }

                Item { Layout.fillWidth: true }

                M3Button {
                    visible: root.mounted
                    label: "Open"
                    icon: "folder_open"
                    variant: "tonal"
                    buttonHeight: 34
                    iconSize: 15
                    labelSize: 11
                    onClicked: root.openRequested()
                }

                M3Button {
                    visible: root.mounted
                    label: "Unmount"
                    icon: "eject"
                    variant: "outlined"
                    buttonHeight: 34
                    iconSize: 15
                    labelSize: 11
                    enabled: !root.busy
                    onClicked: root.unmountRequested()
                }

                M3Button {
                    visible: !root.mounted
                    label: "Mount"
                    icon: "usb"
                    variant: "tonal"
                    buttonHeight: 34
                    iconSize: 15
                    labelSize: 11
                    enabled: !root.busy
                    onClicked: root.mountRequested(root.mountReadOnly)
                }

                M3IconButton {
                    implicitWidth: 34
                    implicitHeight: 34
                    iconSize: 17
                    icon: "power_settings_new"
                    label: "Eject disk"
                    enabled: !root.busy
                    onClicked: root.ejectRequested()
                }
            }
        }
    }
}
