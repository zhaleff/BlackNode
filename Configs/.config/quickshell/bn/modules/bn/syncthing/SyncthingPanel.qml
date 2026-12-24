import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * Syncthing panel: single header + compact Folders/Devices segmented switch
 * flowing straight into the M3E list. The header owns state summary and the
 * only sync action ("Rescan & sync") as a compact tonal button. No second
 * banner/hero card; the list gets the remaining vertical space.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property bool syncBusy: false
    property string section: "folders"
    property string toast: ""
    property string toastIcon: "check_circle"
    property bool toastError: false

    readonly property bool hasError: Syncthing.ok && Syncthing.state === "error"
    readonly property bool sectionHasItems: root.section === "folders"
        ? Syncthing.folders.length > 0
        : Syncthing.devices.length > 0
    readonly property real activeListContentHeight: root.section === "folders"
        ? folderList.contentHeight
        : deviceList.contentHeight
    readonly property real maxSurfaceHeight: Math.max(360, root.height - 96)
    // Space left for the list after header and switch; no hero banner anymore.
    readonly property real maxListHeight: Math.max(96,
        root.maxSurfaceHeight
        - 48
        - headerRow.implicitHeight
        - 10
        - sectionSwitch.implicitHeight
        - 10
        - 40) // room for the snackbar slot
    readonly property real listAreaHeight: {
        if (!Syncthing.ok) return 0;
        if (!root.sectionHasItems) return emptyState.implicitHeight;
        return Math.max(76, Math.min(root.activeListContentHeight, root.maxListHeight));
    }

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function showToast(message, icon, isError) {
        root.toast = message;
        root.toastIcon = icon ?? "check_circle";
        root.toastError = isError === true;
        toastTimer.restart();
    }

    function syncNow() {
        if (root.syncBusy) return;
        if (Syncthing.syncAll()) root.syncBusy = true;
        else root.showToast("Another action is running", "schedule", true);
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
            if (exitCode === 0)
                root.showToast("Rescan & sync complete", "check_circle", false);
            else if (exitCode === 2)
                root.showToast("Rescan requested", "sync", false);
            else
                root.showToast("Sync failed", "error", true);
        }
    }

    PanelNavigation {
        id: navigation
        list: root.section === "devices" ? deviceList : folderList
        tabs: sectionSwitch
        tabCount: 2

        keyActions: ({
            [Qt.Key_S]: () => { root.syncNow(); return true; }
        })

        onTabRequested: index => {
            sectionSwitch.currentIndex = index;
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
        surfaceWidth: Math.min(parent.width - 48, 600)
        surfaceHeight: Math.min(root.maxSurfaceHeight, contentColumn.implicitHeight + 48)
        surfaceRadius: 32
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: 24
            }
            spacing: 14

            // Single header: state summary + actions (web UI, Rescan & sync, close).
            PanelHeader {
                id: headerRow
                title: "Syncthing"
                subtitle: Syncthing.ok
                    ? `Connected · ${Syncthing.webUrl.replace("http://", "")}`
                    : "Offline · local API not reachable"
                icon: Syncthing.ok ? "sync" : "cloud_off"
                iconSize: 44
                iconPoints: 6
                titleSize: 22
                iconContainer: Syncthing.ok
                    ? Appearance.m3colors.m3primaryContainer
                    : Appearance.m3colors.m3errorContainer
                iconColor: Syncthing.ok
                    ? Appearance.m3colors.m3onPrimaryContainer
                    : Appearance.m3colors.m3onErrorContainer

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "open_in_new"
                    label: "Open Syncthing web UI"
                    onClicked: Syncthing.openWebUi()
                }

                M3Button {
                    implicitWidth: 110
                    implicitHeight: 36
                    label: "Rescan & sync"
                    icon: "sync"
                    variant: "tonal"
                    buttonHeight: 36
                    iconSize: 16
                    labelSize: 11
                    enabled: Syncthing.ok && !root.syncBusy
                    onClicked: root.syncNow()
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close Syncthing"
                    onClicked: root.requestClose()
                }
            }

            // Segmented switch flows straight into the M3E list.
            M3SectionSwitch {
                id: sectionSwitch
                Layout.fillWidth: true
                visible: Syncthing.ok
                items: [
                    { label: "Folders", icon: "folder", count: Syncthing.folders.length },
                    { label: "Devices", icon: "devices", count: Syncthing.devices.length }
                ]
                onSelected: index => {
                    root.section = index === 0 ? "folders" : "devices";
                    navigation.select(0);
                }
            }

            Item {
                id: listArea
                Layout.fillWidth: true
                Layout.preferredHeight: root.listAreaHeight
                visible: Syncthing.ok
                clip: true

                Item {
                    id: foldersSection
                    anchors.fill: parent
                    visible: Syncthing.ok && root.section === "folders"
                        && Syncthing.folders.length > 0
                    transform: Translate { id: foldersSlide; y: 0 }

                    onVisibleChanged: if (visible) foldersReveal.restart()

                    ParallelAnimation {
                        id: foldersReveal
                        NumberAnimation {
                            target: foldersSlide
                            property: "y"
                            from: 10
                            to: 0
                            duration: 260
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                        }
                        NumberAnimation {
                            target: foldersSection
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }

                    ListView {
                        id: folderList
                        anchors.fill: parent
                        clip: true
                        spacing: 6
                        boundsBehavior: Flickable.StopAtBounds
                        model: Syncthing.folders
                        PanelWheelHandler { flickable: folderList }

                        add: Transition {
                            NumberAnimation {
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 220
                                easing.type: Easing.OutCubic
                            }
                        }
                        populate: Transition {
                            NumberAnimation {
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 260
                                easing.type: Easing.OutCubic
                            }
                        }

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
                }

                Item {
                    id: devicesSection
                    anchors.fill: parent
                    visible: Syncthing.ok && root.section === "devices"
                        && Syncthing.devices.length > 0
                    transform: Translate { id: devicesSlide; y: 0 }

                    onVisibleChanged: if (visible) devicesReveal.restart()

                    ParallelAnimation {
                        id: devicesReveal
                        NumberAnimation {
                            target: devicesSlide
                            property: "y"
                            from: 10
                            to: 0
                            duration: 260
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                        }
                        NumberAnimation {
                            target: devicesSection
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }

                    ListView {
                        id: deviceList
                        anchors.fill: parent
                        clip: true
                        spacing: 6
                        boundsBehavior: Flickable.StopAtBounds
                        model: Syncthing.devices
                        PanelWheelHandler { flickable: deviceList }

                        add: Transition {
                            NumberAnimation {
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 220
                                easing.type: Easing.OutCubic
                            }
                        }
                        populate: Transition {
                            NumberAnimation {
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 260
                                easing.type: Easing.OutCubic
                            }
                        }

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
                }

                SyncthingEmptyState {
                    id: emptyState
                    anchors.fill: parent
                    visible: Syncthing.ok && !root.sectionHasItems
                    icon: root.section === "folders" ? "folder_off" : "devices_other"
                    title: root.section === "folders"
                        ? "No folders yet"
                        : "No devices paired"
                    message: root.section === "folders"
                        ? "Add a folder in the web UI and it will show up here with live sync progress."
                        : "Share a folder with another device and its connection state will live here."
                    onOpenWebUi: Syncthing.openWebUi()
                }
            }

            // Toast / snackbar slot: expands the panel height so it never covers
            // rows or content. Lift + fade animation preserved.
            Item {
                id: toastSlot
                Layout.fillWidth: true
                Layout.preferredHeight: root.toast.length > 0 ? 40 : 0
                visible: root.toast.length > 0
                clip: true

                Rectangle {
                    id: snackbar
                    anchors.centerIn: parent
                    width: toastRow.implicitWidth + 32
                    height: 40
                    radius: 20
                    color: Appearance.m3colors.m3inverseSurface

                    transform: Translate {
                        id: toastLift
                        y: root.toast.length > 0 ? 0 : 10

                        Behavior on y {
                            NumberAnimation {
                                duration: 240
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.microBounce
                            }
                        }
                    }

                    Row {
                        id: toastRow
                        anchors.centerIn: parent
                        spacing: 8

                        MaterialSymbol {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.toastIcon
                            iconSize: 17
                            color: root.toastError
                                ? Appearance.m3colors.m3error
                                : Appearance.m3colors.m3inversePrimary
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.toast
                            font.pixelSize: 12
                            font.weight: 600
                            color: Appearance.m3colors.m3inverseOnSurface
                        }
                    }
                }
            }
        }
    }
}
