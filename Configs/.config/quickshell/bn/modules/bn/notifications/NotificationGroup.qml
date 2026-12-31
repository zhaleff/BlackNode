import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Typographic app label over the panel surface, plus its stacked cards.
ColumnLayout {
    id: group

    required property var groupData

    property bool selected: false
    property bool animateIn: false
    property int staggerBase: 0
    property var ageFormatter: null

    signal hovered(real sceneX, real sceneY)
    signal selectRequested()
    signal removeRequested(int id)

    spacing: 6

    Item {
        Layout.fillWidth: true
        implicitHeight: 26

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
            anchors {
                left: parent.left
                right: parent.right
                leftMargin: 4
                rightMargin: 4
            }
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            StyledText {
                Layout.fillWidth: true
                text: group.groupData.name
                font.pixelSize: 12
                font.weight: group.selected ? 700 : 600
                elide: Text.ElideRight
                color: group.selected
                    ? Appearance.m3colors.m3onSurface
                    : Appearance.m3colors.m3onSurfaceVariant

                Behavior on color {
                    ColorAnimation { duration: 180 }
                }
            }

            StyledText {
                text: group.groupData.items.length
                font.pixelSize: 11
                font.weight: 600
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: group.selected ? 0.85 : 0.55

                Behavior on opacity { NumberAnimation { duration: 140 } }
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
                    animateIn: group.animateIn
                    staggerMs: Math.min(180, (group.staggerBase + notificationWrapper.index) * 24)
                    timeLabel: group.ageFormatter
                        ? group.ageFormatter(notificationWrapper.modelData.timestamp)
                        : ""
                    onRemoveRequested: group.removeRequested(notificationWrapper.modelData.id)
                }
            }
        }
    }
}
