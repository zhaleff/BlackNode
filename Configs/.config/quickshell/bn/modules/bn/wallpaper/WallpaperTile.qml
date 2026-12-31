import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import Quickshell.Widgets

// Wallpaper thumbnail. Decoded at a bounded size to keep memory low.
ClippingRectangle {
    id: root

    required property string path
    property bool selected: false
    property bool isFolder: false

    signal hovered(real sceneX, real sceneY)
    signal activated()

    radius: 16
    color: Appearance.m3colors.m3surfaceContainerHigh
    property real selectionWidth: root.selected ? 2 : 0
    border.width: root.selectionWidth
    border.color: Appearance.m3colors.m3primary

    Behavior on selectionWidth {
        NumberAnimation { duration: 140 }
    }

    Image {
        anchors.fill: parent
        clip: true
        mipmap: true
        visible: !root.isFolder
        source: root.isFolder ? "" : "file://" + root.path
        sourceSize.width: 360
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }

    MaterialSymbol {
        anchors.centerIn: parent
        visible: root.isFolder
        text: "folder"
        iconSize: 52
        color: Appearance.m3colors.m3primary
    }

    Rectangle {
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 8
        }
        width: Math.min(parent.width - 16, nameText.implicitWidth + 16)
        height: nameText.implicitHeight + 10
        radius: 10
        color: Appearance.withAlpha(Appearance.m3colors.m3surface, 0.8)
        visible: root.selected || root.isFolder

        StyledText {
            id: nameText
            anchors {
                fill: parent
                leftMargin: 8
                rightMargin: 8
            }
            verticalAlignment: Text.AlignVCenter
            text: root.path.split("/").pop()
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 10
            elide: Text.ElideMiddle
            color: Appearance.m3colors.m3onSurface
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: mouse => {
            const scene = mapToItem(null, mouse.x, mouse.y);
            root.hovered(scene.x, scene.y);
        }
        onClicked: root.activated()
    }
}
