import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// Dedicated confirmation dialog for deleting one clipboard item.
Item {
    id: root

    property bool open: false
    property var entry: null
    property bool mounted: false
    readonly property bool isImage: root.entry !== null && Cliphist.entryIsImage(root.entry)
    readonly property var dimensions: root.entry !== null ? Cliphist.entryDimensions(root.entry) : [0, 0]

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
    Accessible.name: "Delete clipboard item"

    Keys.onShortcutOverride: event => {
        if (event.key === Qt.Key_Escape) event.accepted = true;
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.close();
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.entry !== null) root.confirmed();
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
                    icon: "delete"
                    containerColor: Appearance.m3colors.m3errorContainer
                    iconColor: Appearance.m3colors.m3onErrorContainer
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: "Delete item?"
                        font.pixelSize: 20
                        font.weight: 700
                        wrapMode: Text.Wrap
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.isImage
                            ? `Image · ${root.dimensions[0]}×${root.dimensions[1]}`
                            : "Text item"
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: "This removes this item from clipboard history."
                font.pixelSize: 13
                wrapMode: Text.Wrap
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            Rectangle {
                Layout.fillWidth: true
                visible: root.entry !== null
                implicitHeight: previewText.implicitHeight + 24
                radius: 14
                color: Appearance.m3colors.m3surfaceContainerLow

                StyledText {
                    id: previewText
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 12
                    }
                    text: root.entry === null
                        ? ""
                        : root.isImage
                            ? `${root.dimensions[0]} × ${root.dimensions[1]}`
                            : Cliphist.entryText(root.entry)
                    textFormat: Text.PlainText
                    font.pixelSize: 12
                    lineHeight: 1.35
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurface
                }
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
                    label: "Delete"
                    icon: "delete"
                    variant: "filled"
                    destructive: true
                    buttonHeight: 40
                    enabled: root.entry !== null
                    onClicked: root.confirmed()
                }
            }
        }
    }
}
