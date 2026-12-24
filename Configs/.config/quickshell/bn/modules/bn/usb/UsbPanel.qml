import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * Removable storage panel: one list per disk with its partitions, mount and
 * unmount actions, usage bars and an eject action per disk.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property string toast: ""

    readonly property var devices: Usb.devices
    readonly property int mountedCount: Usb.mountedCount
    readonly property real totalSize: {
        let total = 0;
        for (const disk of root.devices) total += Number(disk.size) || 0;
        return total;
    }
    property string selectedPartitionPath: ""

    readonly property var selectedPartition: {
        for (const disk of root.devices)
            for (const part of disk.partitions ?? [])
                if (part.path === root.selectedPartitionPath) return part;
        return null;
    }
    readonly property var selectedDisk: {
        for (const disk of root.devices)
            for (const part of disk.partitions ?? [])
                if (part.path === root.selectedPartitionPath) return disk;
        return null;
    }

    function diskUsed(disk) {
        let used = 0;
        for (const part of disk.partitions ?? [])
            if (part.mounted) used += Number(part.used) || 0;
        return used;
    }

    function diskRatio(disk) {
        const size = Number(disk.size) || 0;
        return size > 0 ? Math.min(1, root.diskUsed(disk) / size) : 0;
    }

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function showToast(message) {
        root.toast = message;
        toastTimer.restart();
    }

    function mount(partition, readOnly) {
        if (Usb.mount(partition.path, readOnly === true)) Usb.busyPath = partition.path;
    }

    function unmount(partition) {
        if (Usb.unmount(partition.path)) Usb.busyPath = partition.path;
    }

    function eject(disk) {
        if (Usb.eject(disk.path)) Usb.busyPath = disk.path;
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:usb"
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
        Usb.refresh();
    }

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: root.ready = true
    }

    Timer {
        interval: Usb.pollInterval
        running: root.ready && !root.closing
        repeat: true
        onTriggered: Usb.refresh()
    }

    Timer {
        id: toastTimer
        interval: 2600
        onTriggered: root.toast = ""
    }

    Connections {
        target: Usb

        function onActionFinished(action, exitCode, message) {
            if (action.startsWith("eject:")) {
                root.showToast(exitCode === 0 ? "You can remove the device" : "Could not eject");
            } else if (action.startsWith("mount:")) {
                root.showToast(exitCode === 0 ? "Mounted" : (message || "Could not mount"));
            } else if (action.startsWith("unmount:")) {
                root.showToast(exitCode === 0 ? "Unmounted" : (message || "Could not unmount"));
            }
        }
    }

    PanelSurface {
        id: surface
        anchors.fill: parent
        opened: root.ready && !root.closing
        surfaceWidth: Math.max(300, Math.min(parent.width - 64, contentColumn.implicitWidth + 40))
        surfaceHeight: Math.min(parent.height - 100, contentColumn.implicitHeight + 40)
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
                title: "Storage"
                subtitle: Usb.ok
                    ? root.devices.length > 0
                        ? `${root.devices.length} device${root.devices.length === 1 ? "" : "s"} · ${root.mountedCount} mounted`
                        : "No USB devices"
                    : "Not reachable"
                icon: "usb"
                iconPoints: 6
                iconContainer: root.devices.length > 0
                    ? Appearance.m3colors.m3primaryContainer
                    : Appearance.m3colors.m3surfaceContainerHighest
                iconColor: root.devices.length > 0
                    ? Appearance.m3colors.m3onPrimaryContainer
                    : Appearance.m3colors.m3onSurfaceVariant

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close storage"
                    onClicked: root.requestClose()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: Usb.ok && root.devices.length === 0
                spacing: 6

                M3CookieBadge {
                    Layout.alignment: Qt.AlignHCenter
                    size: 48
                    points: 7
                    icon: "usb_off"
                    containerColor: Appearance.m3colors.m3surfaceContainerHighest
                    iconColor: Appearance.m3colors.m3onSurfaceVariant
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Plug in a USB device"
                    font.pixelSize: 13
                    font.weight: 600
                    color: Appearance.m3colors.m3onSurface
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "It will show up here with its partitions."
                    font.pixelSize: 10
                    color: Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.7
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: Usb.ok && root.devices.length > 0
                spacing: 6

                M3CountChip {
                    icon: "usb"
                    text: `${root.devices.length} device${root.devices.length === 1 ? "" : "s"}`
                }

                M3CountChip {
                    icon: "link"
                    text: `${root.mountedCount} mounted`
                }

                M3CountChip {
                    visible: root.totalSize > 0
                    icon: "hard_drive"
                    text: Usb.formatSize(root.totalSize)
                }

                Item { Layout.fillWidth: true }
            }

            Repeater {
                model: Usb.ok ? root.devices : []

                delegate: M3Card {
                    id: diskSection
                    required property int index
                    required property var modelData

                    readonly property bool anyMounted: (diskSection.modelData.partitions ?? [])
                        .some(partition => partition.mounted)

                    Layout.fillWidth: true
                    Layout.topMargin: diskSection.index > 0 ? 8 : 0
                    padding: 14
                    opacity: 0
                    transform: Translate { id: diskShift; y: 10 }

                    Component.onCompleted: diskIntro.start()

                    ParallelAnimation {
                        id: diskIntro
                        PauseAnimation { duration: diskSection.index * 70 }
                        NumberAnimation { target: diskSection; property: "opacity"; to: 1; duration: 220 }
                        NumberAnimation { target: diskShift; property: "y"; to: 0; duration: 280; easing.type: Easing.OutCubic }
                    }

                    ColumnLayout {
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                        }
                        spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Item {
                            implicitWidth: 34
                            implicitHeight: 34

                            CookieShape {
                                anchors.fill: parent
                                points: 5
                                color: Appearance.withAlpha(
                                    diskSection.anyMounted
                                        ? Appearance.m3colors.m3primary
                                        : Appearance.m3colors.m3onSurfaceVariant,
                                    0.16)
                            }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                text: String(diskSection.modelData.name).startsWith("mmc")
                                    ? "sd_card"
                                    : "usb"
                                iconSize: 18
                                color: diskSection.anyMounted
                                    ? Appearance.m3colors.m3primary
                                    : Appearance.m3colors.m3onSurfaceVariant
                            }
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: {
                                const model = String(diskSection.modelData.model ?? "").trim();
                                const vendor = String(diskSection.modelData.vendor ?? "").trim();
                                const name = String(diskSection.modelData.path ?? "").replace("/dev/", "");
                                if (model.length > 0 && vendor.length > 0 && !model.startsWith(vendor))
                                    return `${vendor} ${model}`;
                                return model || vendor || name;
                            }
                            font.pixelSize: 13
                            font.weight: 700
                            elide: Text.ElideRight
                            color: Appearance.m3colors.m3onSurface
                        }

                        M3CountChip {
                            icon: "hard_drive"
                            text: Usb.formatSize(diskSection.modelData.size)
                        }

                        M3IconButton {
                            implicitWidth: 30
                            implicitHeight: 30
                            iconSize: 16
                            icon: "eject"
                            label: "Eject device"
                            opacity: hovered ? 1 : 0.6
                            enabled: Usb.busyPath.length === 0
                            onClicked: root.eject(diskSection.modelData)

                            Behavior on opacity {
                                NumberAnimation { duration: 140 }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        spacing: 6

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 3
                            radius: 1.5
                            color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.35)

                            Rectangle {
                                width: parent.width * root.diskRatio(diskSection.modelData)
                                height: parent.height
                                radius: parent.radius
                                color: Appearance.m3colors.m3primary

                                Behavior on width {
                                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                                }
                            }
                        }

                        StyledText {
                            text: `${Math.round(root.diskRatio(diskSection.modelData) * 100)}%`
                            font.pixelSize: 9
                            font.weight: 700
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    Repeater {
                        model: diskSection.modelData.partitions ?? []

                        delegate: UsbPartitionRow {
                            id: partitionRow
                            required property int index
                            required property var modelData

                            Layout.fillWidth: true
                            partition: partitionRow.modelData
                            index: partitionRow.index
                            count: diskSection.modelData.partitions.length
                            busy: Usb.busyPath === partitionRow.modelData.path
                            onMountRequested: root.mount(partitionRow.modelData, false)
                            onUnmountRequested: root.unmount(partitionRow.modelData)
                            onOpenRequested: Usb.openFolder(partitionRow.modelData.mountpoint)
                            onDetailsRequested: root.selectedPartitionPath = partitionRow.modelData.path
                        }
                    }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(220, errorColumn.implicitHeight + 32)
                visible: !Usb.ok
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
                        icon: "usb_off"
                        containerColor: Appearance.m3colors.m3errorContainer
                        iconColor: Appearance.m3colors.m3onErrorContainer
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Storage is not reachable"
                        font.pixelSize: 15
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: Usb.error.length > 0 ? Usb.error : "lsblk or udisks2 is not responding"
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
                        onClicked: Usb.refresh()
                    }
                }
            }

            Item { Layout.fillHeight: true }
        }

        UsbPartitionSheet {
            anchors.fill: parent
            z: 10
            partition: root.selectedPartition
            disk: root.selectedDisk
            busy: root.selectedPartition !== null
                && Usb.busyPath === root.selectedPartition.path
            onCloseRequested: root.selectedPartitionPath = ""
            onMountRequested: readOnly => root.mount(root.selectedPartition, readOnly)
            onUnmountRequested: root.unmount(root.selectedPartition)
            onEjectRequested: {
                if (root.selectedDisk) root.eject(root.selectedDisk);
                root.selectedPartitionPath = "";
            }
            onOpenRequested: {
                if (root.selectedPartition) Usb.openFolder(root.selectedPartition.mountpoint);
                root.selectedPartitionPath = "";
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
