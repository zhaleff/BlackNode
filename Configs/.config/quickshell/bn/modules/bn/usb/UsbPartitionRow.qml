import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One USB partition: filesystem, capacity, usage, mount state and actions.
ExpressiveListItem {
    id: row

    required property var partition

    property bool busy: false

    signal mountRequested()
    signal unmountRequested()
    signal openRequested()
    signal detailsRequested()

    interactive: false
    padding: 12

    readonly property bool mounted: row.partition.mounted === true
    readonly property real total: row.partition.total ?? 0
    readonly property real used: row.partition.used ?? 0
    readonly property real ratio: row.total > 0 ? Math.min(1, row.used / row.total) : 0
    readonly property string title: row.partition.label
        || row.partition.fstype
        || row.partition.name
    readonly property string fsIcon: {
        const fs = String(row.partition.fstype ?? "").toLowerCase();
        if (fs === "iso9660" || fs === "udf") return "album";
        if (fs === "vfat" || fs === "fat" || fs === "exfat") return "folder";
        if (fs === "ntfs" || fs === "ntfs3") return "window";
        if (fs.startsWith("ext") || fs === "btrfs" || fs === "xfs") return "hard_drive";
        return "usb";
    }
    readonly property color stateColor: row.mounted
        ? Appearance.m3colors.m3primary
        : Appearance.m3colors.m3onSurfaceVariant

    onMountedChanged: {
        iconCookie.scale = 1.16;
        pop.start();
    }

    SpringAnimation {
        id: pop
        target: iconCookie
        property: "scale"
        to: 1
        spring: 3.6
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
                id: iconCookie
                anchors.fill: parent
                points: 5
                color: Appearance.withAlpha(row.stateColor, 0.16)

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: row.fsIcon
                iconSize: 19
                color: row.stateColor

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                StyledText {
                    Layout.fillWidth: true
                    text: row.title
                    font.pixelSize: 13
                    font.weight: 600
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurface
                }

                M3CountChip {
                    icon: "hard_drive"
                    text: Usb.formatSize(row.partition.size)
                }

                M3CountChip {
                    visible: String(row.partition.fstype ?? "").length > 0
                    text: row.partition.fstype
                }

                M3CountChip {
                    visible: row.partition.ro === true
                    text: "Read-only"
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 5

                MaterialSymbol {
                    text: row.mounted ? "link" : "link_off"
                    iconSize: 12
                    color: row.stateColor
                }

                StyledText {
                    Layout.fillWidth: true
                    text: row.mounted ? row.partition.mountpoint : "Not mounted"
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.8
                }

                StyledText {
                    visible: row.mounted && row.total > 0
                    text: `${Usb.formatSize(Math.max(0, row.total - row.used))} free`
                    font.pixelSize: 10
                    color: Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.7
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: row.mounted && row.total > 0
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: 2
                    color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.4)
                    Accessible.role: Accessible.ProgressBar
                    Accessible.name: "Partition usage"
                    Accessible.description: `${Math.round(row.ratio * 100)} percent used`

                    Rectangle {
                        width: parent.width * row.ratio
                        height: parent.height
                        radius: parent.radius
                        color: row.ratio > 0.9
                            ? Appearance.m3colors.m3error
                            : Appearance.m3colors.m3primary

                        Behavior on width {
                            NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                        }
                        Behavior on color {
                            ColorAnimation { duration: 220 }
                        }
                    }
                }

                StyledText {
                    text: `${Math.round(row.ratio * 100)}%`
                    font.pixelSize: 9
                    font.weight: 700
                    color: Appearance.m3colors.m3onSurfaceVariant
                }
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 30
            implicitHeight: 30
            iconSize: 16
            icon: "settings"
            label: "Partition details"
            opacity: hovered ? 1 : 0.5
            onClicked: row.detailsRequested()

            Behavior on opacity {
                NumberAnimation { duration: 140 }
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            visible: row.mounted && !row.busy
            implicitWidth: 32
            implicitHeight: 32
            iconSize: 17
            icon: "folder_open"
            label: "Open in file manager"
            opacity: hovered ? 1 : 0.6
            onClicked: row.openRequested()

            Behavior on opacity {
                NumberAnimation { duration: 140 }
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            visible: !row.busy
            implicitWidth: 32
            implicitHeight: 32
            iconSize: 17
            icon: row.mounted ? "eject" : "usb"
            label: row.mounted ? "Unmount partition" : "Mount partition"
            opacity: hovered ? 1 : 0.6
            onClicked: row.mounted ? row.unmountRequested() : row.mountRequested()

            Behavior on opacity {
                NumberAnimation { duration: 140 }
            }
        }

        M3LoadingIndicator {
            Layout.alignment: Qt.AlignVCenter
            visible: row.busy
            contained: true
            size: 28
            running: row.busy
            label: "Working on USB storage"
        }
    }
}
