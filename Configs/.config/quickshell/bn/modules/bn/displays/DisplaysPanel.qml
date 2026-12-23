import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property bool refreshing: false

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function triggerRefresh() {
        if (root.refreshing) return;
        root.refreshing = true;
        refreshTimer.restart();
        Displays.refresh();
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:displays"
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
        Displays.refresh();
        readyTimer.start();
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

    PanelSurface {
        anchors.fill: parent
        surfaceWidth: Math.min(parent.width - 64, 760)
        surfaceHeight: Math.min(parent.height - 100, contentColumn.implicitHeight + 40)
        opened: root.ready && !root.closing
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
                title: "Displays"
                subtitle: `${Displays.monitors.length} monitor${Displays.monitors.length === 1 ? "" : "s"}`
                icon: "monitor"
                iconPoints: 7 // M3E Cookie7Sided

                M3RefreshButton {
                    label: "Refresh displays"
                    refreshing: root.refreshing
                    onClicked: root.triggerRefresh()
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close displays"
                    onClicked: root.requestClose()
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(Math.max(monitorList.contentHeight, 160), 420)

                ListView {
                    id: monitorList
            PanelWheelHandler { flickable: monitorList }
                    anchors.fill: parent
                    clip: true
                    spacing: 8
                    boundsBehavior: Flickable.StopAtBounds
                    model: Displays.monitors
                    delegate: Item {
                        id: monitorWrapper
                        required property int index
                        required property var modelData

                        width: ListView.view.width
                        implicitHeight: displayCard.implicitHeight

                        DisplayCard {
                            id: displayCard
                            width: parent.width
                            monitor: monitorWrapper.modelData
                        }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: Displays.monitors.length === 0
                    spacing: 12

                    M3CookieBadge {
                        Layout.alignment: Qt.AlignHCenter
                        size: 64
                        points: 7
                        icon: "monitor"
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Displays.error.length > 0 ? Displays.error : "No displays found"
                        font.pixelSize: 15
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        visible: Displays.error.length === 0
                        text: "Connect a monitor and refresh"
                        font.pixelSize: 12
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }
        }
    }
}
