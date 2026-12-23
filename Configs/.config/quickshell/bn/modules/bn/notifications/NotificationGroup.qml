import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// App group header plus its expandable notification cards.
ColumnLayout {
    id: group

    required property var groupData

    property bool selected: false
    property int expandedId: -1
    property var ageFormatter: null

    signal dismissRequested(string appname)
    signal hovered(real sceneX, real sceneY)
    signal selectRequested()
    signal expandRequested(int id)
    signal removeRequested(int id)

    spacing: 6

    Item {
        Layout.fillWidth: true
        implicitHeight: groupHeader.implicitHeight

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: group.selected
                ? Appearance.withAlpha(Appearance.m3colors.m3primary, 0.08)
                : "transparent"
            border.width: group.selected ? 1 : 0
            border.color: Appearance.withAlpha(Appearance.m3colors.m3primary, 0.5)

            Behavior on color {
                ColorAnimation { duration: 160 }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: mouse => {
                const scene = mapToItem(null, mouse.x, mouse.y);
                group.hovered(scene.x, scene.y);
            }
            onClicked: group.selectRequested()
        }

        RowLayout {
            id: groupHeader
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            spacing: 8

            StyledText {
                Layout.fillWidth: true
                text: group.groupData.name
                font.pixelSize: 12
                font.weight: 600
                elide: Text.ElideRight
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            StyledText {
                text: group.groupData.items.length
                font.pixelSize: 11
                opacity: 0.6
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            M3IconButton {
                implicitWidth: 28
                implicitHeight: 28
                iconSize: 18
                icon: "close"
                label: "Dismiss group"
                onClicked: group.dismissRequested(group.groupData.name)
            }
        }
    }

    Repeater {
        model: group.groupData.items

        delegate: Item {
            id: notificationWrapper
            required property var modelData

            Layout.fillWidth: true
            implicitHeight: notificationCard.implicitHeight

            NotificationCard {
                id: notificationCard
                width: parent.width
                notification: notificationWrapper.modelData
                expanded: group.expandedId === notificationWrapper.modelData.id
                timeLabel: group.ageFormatter
                    ? group.ageFormatter(notificationWrapper.modelData.timestamp)
                    : ""
                onExpandRequested: group.expandRequested(notificationWrapper.modelData.id)
                onRemoveRequested: group.removeRequested(notificationWrapper.modelData.id)
            }
        }
    }
}
