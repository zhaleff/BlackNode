import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Dedicated confirmation dialog for wiping unpinned clipboard history.
Item {
    id: root

    property bool open: false
    property int entryCount: 0
    property int pinCount: 0
    property bool mounted: false

    signal dismissed()
    signal confirmed()

    function close() {
        root.dismissed();
    }

    onOpenChanged: {
        if (root.open) {
            closeTimer.stop();
            root.mounted = true;
            Qt.callLater(() => root.forceActiveFocus());
        } else if (root.mounted) {
            closeTimer.restart();
        }
    }

    Component.onCompleted: {
        if (root.open) root.mounted = true;
    }

    Timer {
        id: closeTimer
        interval: 180
        onTriggered: root.mounted = false
    }

    anchors.fill: parent
    visible: root.mounted
    enabled: root.open
    focus: true
    opacity: root.open ? 1 : 0

    Accessible.role: Accessible.Dialog
    Accessible.name: "Clear clipboard history"

    Keys.onShortcutOverride: event => {
        if (event.key === Qt.Key_Escape) event.accepted = true;
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.close();
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.entryCount > 0) root.confirmed();
            event.accepted = true;
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 160
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 28
        color: Appearance.withAlpha(Appearance.m3colors.m3scrim, 0.4)

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
            onWheel: wheel => wheel.accepted = true
        }
    }

    M3Card {
        anchors.centerIn: parent
        width: Math.min(440, parent.width - 48)
        implicitHeight: dialogColumn.implicitHeight + 48
        padding: 0
        radius: 28
        color: Appearance.m3colors.m3surfaceContainerHigh
        scale: root.open ? 1 : 0.94

        Behavior on scale {
            SpringAnimation { spring: 3.4; damping: 0.62 }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: {}
            onWheel: wheel => wheel.accepted = true
        }

        ColumnLayout {
            id: dialogColumn
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 24
            }
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                M3CookieBadge {
                    Layout.alignment: Qt.AlignTop
                    size: 44
                    points: 6
                    icon: "delete_sweep"
                    containerColor: Appearance.m3colors.m3errorContainer
                    iconColor: Appearance.m3colors.m3onErrorContainer
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: "Clear clipboard history?"
                        font.pixelSize: 20
                        font.weight: 700
                        wrapMode: Text.Wrap
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: `${root.entryCount} unpinned · ${root.pinCount} pinned`
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: "This removes unpinned clipboard history. Pinned items will stay."
                font.pixelSize: 13
                wrapMode: Text.Wrap
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8

                Item { Layout.fillWidth: true }

                M3Button {
                    label: "Cancel"
                    variant: "text"
                    buttonHeight: 40
                    onClicked: root.close()
                }

                M3Button {
                    label: `Clear ${root.entryCount}`
                    icon: "delete_sweep"
                    variant: "filled"
                    destructive: true
                    buttonHeight: 40
                    enabled: root.entryCount > 0
                    onClicked: root.confirmed()
                }
            }
        }
    }
}
