import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * Syncthing panel. One column on narrow surfaces with Folders/Devices tabs,
 * two columns on wide ones. It only renders the service snapshot; every
 * action is delegated to the helper through the Syncthing service.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property bool refreshing: false
    property string section: "folders"
    property string rescanning: ""
    property string toast: ""

    readonly property bool wide: surface.surfaceWidth >= 720
    readonly property string stateLabel: {
        if (!Syncthing.ok) return "Not reachable";
        if (Syncthing.paused) return "Paused";
        if (Syncthing.state === "error") return "Sync error";
        if (Syncthing.state === "syncing") return "Syncing";
        return "Idle";
    }

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function manualRefresh() {
        root.refreshing = true;
        refreshTimer.restart();
        Syncthing.refresh();
    }

    function showToast(message) {
        root.toast = message;
        toastTimer.restart();
    }

    function rescanFolder(id) {
        if (root.rescanning.length > 0) return;
        if (Syncthing.rescanFolder(id)) root.rescanning = id;
        else root.showToast("Another action is running");
    }

    function rescanAll() {
        if (root.rescanning.length > 0) return;
        if (Syncthing.rescanAll()) root.rescanning = "*";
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

    // Poll only while the panel is loaded; the service keeps the last data.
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
        onTriggered: root.ready = true
    }

    Timer {
        id: refreshTimer
        interval: 1200
        onTriggered: root.refreshing = false
    }

    Timer {
        id: toastTimer
        interval: 2000
        onTriggered: root.toast = ""
    }

    Connections {
        target: Syncthing

        function onActionFinished(action, exitCode) {
            if (!action.startsWith("rescan")) return;
            root.rescanning = "";
            root.showToast(exitCode === 0
                ? "Rescan done"
                : exitCode === 2 ? "Rescan requested" : "Rescan failed");
        }
    }

    PanelNavigation {
        id: navigation
        list: root.section === "devices" ? deviceList : folderList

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
        surfaceWidth: Math.min(parent.width - 64, 880)
        surfaceHeight: Math.max(400, Math.min(parent.height - 100, contentColumn.implicitHeight + 40))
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

                M3RefreshButton {
                    label: "Refresh Syncthing"
                    refreshing: root.refreshing
                    onClicked: root.manualRefresh()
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

            GridLayout {
                id: grid
                Layout.fillWidth: true
                columns: root.wide ? 2 : 1
                columnSpacing: 12
                rowSpacing: 12
                opacity: root.ready ? 1 : 0
                scale: root.ready ? 1 : 0.98

                Behavior on opacity {
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }
                Behavior on scale {
                    NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                }

                SyncthingHero {
                    Layout.columnSpan: grid.columns
                    Layout.fillWidth: true
                    compact: !root.wide
                    rescanning: root.rescanning === "*"
                    onRescanRequested: root.rescanAll()
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.columnSpan: grid.columns
                    visible: !root.wide && Syncthing.ok
                    spacing: 2

                    Repeater {
                        model: [
                            { key: "folders", label: "Folders", icon: "folder" },
                            { key: "devices", label: "Devices", icon: "devices" }
                        ]

                        delegate: Item {
                            id: tabItem
                            required property var modelData

                            readonly property bool active: root.section === tabItem.modelData.key

                            Layout.fillWidth: true
                            implicitHeight: 34

                            StyledText {
                                anchors.centerIn: parent
                                text: tabItem.modelData.label
                                font.pixelSize: 12
                                font.weight: tabItem.active ? 700 : 500
                                color: tabItem.active
                                    ? Appearance.m3colors.m3primary
                                    : Appearance.m3colors.m3onSurfaceVariant

                                Behavior on color {
                                    ColorAnimation { duration: 180 }
                                }
                            }

                            Rectangle {
                                anchors {
                                    left: parent.left
                                    bottom: parent.bottom
                                    margins: 8
                                }
                                height: 2
                                radius: 1
                                color: Appearance.m3colors.m3primary
                                width: tabItem.active ? parent.width - 16 : 0

                                Behavior on width {
                                    NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.section = tabItem.modelData.key;
                                    navigation.select(0);
                                }
                            }
                        }
                    }
                }

                M3Card {
                    Layout.fillWidth: true
                    visible: Syncthing.ok && (root.wide || root.section === "folders")
                    padding: 14

                    ColumnLayout {
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                        }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            MaterialSymbol {
                                text: "folder"
                                iconSize: 16
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }

                            StyledText {
                                text: "Folders"
                                font.pixelSize: 13
                                font.weight: 700
                                color: Appearance.m3colors.m3onSurface
                            }

                            M3CountChip {
                                text: Syncthing.folders.length
                            }

                            Item { Layout.fillWidth: true }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.max(72, Math.min(folderList.contentHeight, 240))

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
                                        busy: root.rescanning === folderWrapper.modelData.id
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
                }

                M3Card {
                    Layout.fillWidth: true
                    visible: Syncthing.ok && (root.wide || root.section === "devices")
                    padding: 14

                    ColumnLayout {
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                        }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            MaterialSymbol {
                                text: "devices"
                                iconSize: 16
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }

                            StyledText {
                                text: "Devices"
                                font.pixelSize: 13
                                font.weight: 700
                                color: Appearance.m3colors.m3onSurface
                            }

                            M3CountChip {
                                text: Syncthing.devices.length
                            }

                            Item { Layout.fillWidth: true }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.max(72, Math.min(deviceList.contentHeight, 200))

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
                }

                Rectangle {
                    Layout.columnSpan: grid.columns
                    Layout.fillWidth: true
                    Layout.preferredHeight: 260
                    visible: !Syncthing.ok
                    radius: 24
                    color: Appearance.m3colors.m3surfaceContainerHigh

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 40, 420)
                        spacing: 10

                        M3CookieBadge {
                            Layout.alignment: Qt.AlignHCenter
                            size: 64
                            points: 7
                            icon: "cloud_off"
                            containerColor: Appearance.m3colors.m3errorContainer
                            iconColor: Appearance.m3colors.m3onErrorContainer
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Syncthing is not reachable"
                            font.pixelSize: 16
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

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 8

                            M3Button {
                                label: "Retry"
                                icon: "refresh"
                                variant: "tonal"
                                buttonHeight: 36
                                iconSize: 16
                                labelSize: 12
                                onClicked: root.manualRefresh()
                            }

                            M3Button {
                                label: "Open Web UI"
                                icon: "open_in_new"
                                variant: "outlined"
                                buttonHeight: 36
                                iconSize: 16
                                labelSize: 12
                                onClicked: Syncthing.openWebUi()
                            }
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

        Item {
            id: keyCatcher
            anchors.fill: parent
            focus: true

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Tab) {
                    root.section = root.section === "folders" ? "devices" : "folders";
                    navigation.select(0);
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_R && event.modifiers === Qt.NoModifier) {
                    root.manualRefresh();
                    event.accepted = true;
                    return;
                }
                if (navigation.handleKey(event)) event.accepted = true;
            }
        }
    }
}
