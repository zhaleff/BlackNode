import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * Syncthing panel: one compact column with a status hero, a Folders/Devices
 * segmented switch and expressive lists. The only sync control is the hero's
 * "Rescan & sync" action; everything else delegates to the helper.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property bool syncBusy: false
    property string section: "folders"
    property string toast: ""

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function showToast(message) {
        root.toast = message;
        toastTimer.restart();
    }

    function syncNow() {
        if (root.syncBusy) return;
        if (Syncthing.syncAll()) root.syncBusy = true;
        else root.showToast("Another action is running");
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:syncthing"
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

    Component.onCompleted: readyTimer.start()

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (navigation.handleKey(event)) event.accepted = true;
        }
    }

    Timer {
        interval: Syncthing.pollInterval
        running: root.ready && !root.closing
        repeat: true
        triggeredOnStart: true
        onTriggered: Syncthing.refresh()
    }

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            keyCatcher.forceActiveFocus();
        }
    }

    Timer {
        id: toastTimer
        interval: 2200
        onTriggered: root.toast = ""
    }

    Connections {
        target: Syncthing

        function onActionFinished(action, exitCode) {
            if (action !== "sync:*") return;
            root.syncBusy = false;
            root.showToast(exitCode === 0
                ? "Rescan & sync complete"
                : exitCode === 2 ? "Rescan requested" : "Sync failed");
        }
    }

    PanelNavigation {
        id: navigation
        list: root.section === "devices" ? deviceList : folderList
        tabs: sectionTabs
        tabCount: 2

        keyActions: ({
            [Qt.Key_S]: () => { root.syncNow(); return true; }
        })

        onTabRequested: index => {
            sectionTabs.currentIndex = index;
            root.section = index === 0 ? "folders" : "devices";
            navigation.select(0);
        }

        onActivated: index => {
            if (root.section === "devices") {
                const device = Syncthing.devices[index];
                if (!device) return;
                if (device.paused) Syncthing.resumeDevice(device.id);
                else Syncthing.pauseDevice(device.id);
            } else {
                const folder = Syncthing.folders[index];
                if (!folder) return;
                if (folder.paused) Syncthing.resumeFolder(folder.id);
                else Syncthing.pauseFolder(folder.id);
            }
        }
        onCloseRequested: root.requestClose()
    }

    PanelSurface {
        id: surface
        anchors.fill: parent
        opened: root.ready && !root.closing
        surfaceWidth: Math.min(parent.width - 64, 520)
        surfaceHeight: Math.max(280, Math.min(parent.height - 100, contentColumn.implicitHeight + 40))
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
                title: "Syncthing"
                subtitle: Syncthing.ok
                    ? `API local · ${Syncthing.webUrl.replace("http://", "")}`
                    : "API local · not reachable"
                icon: "sync"
                iconPoints: 6
                iconContainer: Syncthing.state === "error" || !Syncthing.ok
                    ? Appearance.m3colors.m3errorContainer
                    : Appearance.m3colors.m3primaryContainer
                iconColor: Syncthing.state === "error" || !Syncthing.ok
                    ? Appearance.m3colors.m3onErrorContainer
                    : Appearance.m3colors.m3onPrimaryContainer

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 8
                    implicitHeight: 8
                    radius: 4
                    color: Syncthing.ok
                        ? Appearance.m3colors.m3primary
                        : Appearance.m3colors.m3error
                    Accessible.role: Accessible.Indicator
                    Accessible.name: Syncthing.ok ? "API connected" : "API disconnected"

                    Behavior on color {
                        ColorAnimation { duration: 240 }
                    }

                    SequentialAnimation on opacity {
                        running: Syncthing.ok
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.45; duration: 900; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
                        onRunningChanged: if (!running) parent.opacity = 1
                    }
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "open_in_new"
                    label: "Open Syncthing web UI"
                    onClicked: Syncthing.openWebUi()
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close Syncthing"
                    onClicked: root.requestClose()
                }
            }

            ColumnLayout {
                id: mainColumn
                Layout.fillWidth: true
                spacing: 12
                opacity: root.ready ? 1 : 0
                scale: root.ready ? 1 : 0.98

                Behavior on opacity {
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }
                Behavior on scale {
                    NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                }

                SyncthingHero {
                    Layout.fillWidth: true
                    busy: root.syncBusy
                    onSyncRequested: root.syncNow()
                }

                M3SegmentedButton {
                    id: sectionTabs
                    Layout.alignment: Qt.AlignHCenter
                    visible: Syncthing.ok
                    items: [{ label: "Folders" }, { label: "Devices" }]
                    currentIndex: root.section === "folders" ? 0 : 1
                    onSelected: index => {
                        root.section = index === 0 ? "folders" : "devices";
                        navigation.select(0);
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: Syncthing.ok && root.section === "folders"
                    spacing: 6

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.max(72, Math.min(folderList.contentHeight, 300))

                        ListView {
                            id: folderList
                            anchors.fill: parent
                            clip: true
                            spacing: 2
                            boundsBehavior: Flickable.StopAtBounds
                            model: Syncthing.folders
                            PanelWheelHandler { flickable: folderList }

                            delegate: Item {
                                id: folderWrapper
                                required property int index
                                required property var modelData

                                width: ListView.view.width
                                implicitHeight: folderItem.implicitHeight

                                SyncthingFolderRow {
                                    id: folderItem
                                    width: parent.width
                                    folder: folderWrapper.modelData
                                    index: folderWrapper.index
                                    count: Syncthing.folders.length
                                    selected: root.section === "folders"
                                        && navigation.selectedIndex === folderWrapper.index
                                    onHovered: (sceneX, sceneY) => {
                                        if (root.section === "folders")
                                            navigation.hover(folderWrapper.index, sceneX, sceneY);
                                    }
                                    onOpenRequested: Syncthing.openFolder(folderWrapper.modelData.path)
                                }
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            visible: folderList.count === 0
                            spacing: 6

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: "No folders configured"
                                font.pixelSize: 12
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }

                            M3Button {
                                Layout.alignment: Qt.AlignHCenter
                                label: "Open Web UI"
                                icon: "open_in_new"
                                variant: "text"
                                buttonHeight: 30
                                iconSize: 14
                                labelSize: 11
                                onClicked: Syncthing.openWebUi()
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: Syncthing.ok && root.section === "devices"
                    spacing: 6

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.max(72, Math.min(deviceList.contentHeight, 300))

                        ListView {
                            id: deviceList
                            anchors.fill: parent
                            clip: true
                            spacing: 2
                            boundsBehavior: Flickable.StopAtBounds
                            model: Syncthing.devices
                            PanelWheelHandler { flickable: deviceList }

                            delegate: Item {
                                id: deviceWrapper
                                required property int index
                                required property var modelData

                                width: ListView.view.width
                                implicitHeight: deviceItem.implicitHeight

                                SyncthingDeviceRow {
                                    id: deviceItem
                                    width: parent.width
                                    device: deviceWrapper.modelData
                                    index: deviceWrapper.index
                                    count: Syncthing.devices.length
                                    selected: root.section === "devices"
                                        && navigation.selectedIndex === deviceWrapper.index
                                    onHovered: (sceneX, sceneY) => {
                                        if (root.section === "devices")
                                            navigation.hover(deviceWrapper.index, sceneX, sceneY);
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            visible: deviceList.count === 0
                            spacing: 6

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: "No other devices configured"
                                font.pixelSize: 12
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }

                            M3Button {
                                Layout.alignment: Qt.AlignHCenter
                                label: "Open Web UI"
                                icon: "open_in_new"
                                variant: "text"
                                buttonHeight: 30
                                iconSize: 14
                                labelSize: 11
                                onClicked: Syncthing.openWebUi()
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 220
                    visible: !Syncthing.ok
                    radius: 24
                    color: Appearance.m3colors.m3surfaceContainerHigh

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 40, 380)
                        spacing: 8

                        M3CookieBadge {
                            Layout.alignment: Qt.AlignHCenter
                            size: 56
                            points: 7
                            icon: "cloud_off"
                            containerColor: Appearance.m3colors.m3errorContainer
                            iconColor: Appearance.m3colors.m3onErrorContainer
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Syncthing is not reachable"
                            font.pixelSize: 15
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurface
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            text: Syncthing.error.length > 0
                                ? Syncthing.error
                                : `Check that the daemon is running at ${Syncthing.webUrl}`
                            font.pixelSize: 12
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }

                        M3Button {
                            Layout.alignment: Qt.AlignHCenter
                            label: "Open Web UI"
                            icon: "open_in_new"
                            variant: "tonal"
                            buttonHeight: 36
                            iconSize: 16
                            labelSize: 12
                            onClicked: Syncthing.openWebUi()
                        }
                    }
                }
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
