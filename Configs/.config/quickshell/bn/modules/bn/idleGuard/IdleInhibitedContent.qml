import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Inhibited state: compact inhibitor countdown with a cancel action.
RowLayout {
    id: root

    required property string countdownLabel

    signal dismissRequested()

    spacing: 12

    M3CookieBadge {
        Layout.alignment: Qt.AlignVCenter
        size: 34
        points: 4
        icon: "coffee"
        containerColor: Appearance.m3colors.m3secondaryContainer
        iconColor: Appearance.m3colors.m3onSecondaryContainer
    }

    ColumnLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: 0

        StyledText {
            text: "Idle paused"
            font.pixelSize: 14
            font.weight: 800
            color: Appearance.m3colors.m3onSurface
        }

        StyledText {
            text: "Stay awake inhibitor active"
            font.pixelSize: 11
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }

    Rectangle {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: countdownText.implicitWidth + 20
        implicitHeight: 28
        radius: 14
        color: Appearance.m3colors.m3secondaryContainer

        StyledText {
            id: countdownText
            anchors.centerIn: parent
            text: root.countdownLabel
            font.pixelSize: 12
            font.weight: 800
            color: Appearance.m3colors.m3onSecondaryContainer
        }
    }

    M3IconButton {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 36
        implicitHeight: 36
        iconSize: 18
        icon: "close"
        variant: "tonal"
        label: "Cancel idle inhibition"
        onClicked: root.dismissRequested()
    }
}
