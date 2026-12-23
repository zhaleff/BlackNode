import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// App group header plus its tightly grouped notification rows.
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
        implicitHeight: 34

        Rectangle {
            anchors.fill: parent
            radius: 10
            color: group.selected
                ? Appearance.m3colors.m3surfaceContainerHigh
                : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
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
            anchors.leftMargin: 10
            anchors.rightMargin: 2
            spacing: 8

            StyledText {
                Layout.fillWidth: true
                text: group.groupData.name
                font.pixelSize: 12
                font.weight: 700
                elide: Text.ElideRight
                color: group.selected
                    ? Appearance.m3colors.m3onSurface
                    : Appearance.m3colors.m3onSurfaceVariant

                Behavior on color {
                    ColorAnimation { duration: 140 }
                }
            }

            StyledText {
                text: group.groupData.items.length
                font.pixelSize: 11
                font.weight: 600
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: group.selected ? 0.85 : 0.6
            }

            M3IconButton {
                implicitWidth: 28
                implicitHeight: 28
                iconSize: 18
                icon: "close"
                label: "Dismiss group"
                opacity: 0.7
                onClicked: group.dismissRequested(group.groupData.name)
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        Repeater {
            model: group.groupData.items

            delegate: Item {
                id: notificationWrapper
                required property var modelData
                required property int index

                Layout.fillWidth: true
                implicitHeight: notificationCard.implicitHeight

                NotificationCard {
                    id: notificationCard
                    width: parent.width
                    notification: notificationWrapper.modelData
                    index: notificationWrapper.index
                    count: group.groupData.items.length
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
}
