import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One task row: completion, title, notes, due badge and row actions.
ExpressiveListItem {
    id: card

    required property var task

    property string dueLabel: ""
    property bool overdue: false
    property bool soon: false

    readonly property bool alarm: !card.task.done && !card.task.notified && (card.overdue || card.soon)
    readonly property color titleColor: card.task.done
        ? Appearance.m3colors.m3onSurfaceVariant
        : card.selected
            ? Appearance.m3colors.m3onSecondaryContainer
            : Appearance.m3colors.m3onSurface

    signal selectRequested()
    signal editRequested()
    signal deleteRequested()

    onClicked: card.selectRequested()

    RowLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 8

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 36
            implicitHeight: 36
            iconSize: 20
            icon: card.task.done ? "check_circle" : "radio_button_unchecked"
            variant: card.task.done ? "tonal" : "standard"
            foregroundColor: card.selected ? Appearance.m3colors.m3onSecondaryContainer : "transparent"
            label: card.task.done ? "Mark as pending" : "Mark as done"
            onClicked: Tasks.toggle(card.task.id)
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            StyledText {
                Layout.fillWidth: true
                text: card.task.title
                font.pixelSize: 14
                font.weight: 600
                font.strikeout: card.task.done
                wrapMode: Text.Wrap
                color: card.titleColor
                opacity: card.task.done ? 0.7 : 1
            }

            StyledText {
                Layout.fillWidth: true
                visible: card.task.notes.length > 0
                text: card.task.notes
                font.pixelSize: 12
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
                color: card.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : Appearance.m3colors.m3onSurfaceVariant
                opacity: card.selected ? 0.78 : 1
            }

            Rectangle {
                Layout.alignment: Qt.AlignLeft
                visible: card.task.dueTimestamp > 0
                implicitWidth: dueRow.implicitWidth + 16
                implicitHeight: 22
                radius: 11
                color: card.task.done || card.task.notified
                    ? Appearance.m3colors.m3surfaceContainerHighest
                    : card.alarm
                        ? Appearance.m3colors.m3errorContainer
                        : Appearance.m3colors.m3secondaryContainer

                Row {
                    id: dueRow
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.task.notified ? "notifications_active" : "schedule"
                        iconSize: 13
                        color: card.task.done || card.task.notified
                            ? Appearance.m3colors.m3onSurfaceVariant
                            : card.alarm
                                ? Appearance.m3colors.m3onErrorContainer
                                : Appearance.m3colors.m3onSecondaryContainer
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.dueLabel
                        font.pixelSize: 10
                        font.weight: 600
                        color: card.task.done || card.task.notified
                            ? Appearance.m3colors.m3onSurfaceVariant
                            : card.alarm
                                ? Appearance.m3colors.m3onErrorContainer
                                : Appearance.m3colors.m3onSecondaryContainer
                    }
                }
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 32
            implicitHeight: 32
            iconSize: 18
            icon: "edit"
            label: "Edit task"
            foregroundColor: card.selected ? Appearance.m3colors.m3onSecondaryContainer : "transparent"
            opacity: card.active || card.selected ? 1 : 0.55
            onClicked: card.editRequested()

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 32
            implicitHeight: 32
            iconSize: 20
            icon: "delete"
            label: "Delete task"
            foregroundColor: card.selected ? Appearance.m3colors.m3onSecondaryContainer : "transparent"
            opacity: card.active || card.selected ? 1 : 0.55
            onClicked: card.deleteRequested()

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
