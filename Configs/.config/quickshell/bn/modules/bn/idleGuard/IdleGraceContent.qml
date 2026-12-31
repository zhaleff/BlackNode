import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Grace state after hypridle resumed: the warning countdown is paused so the
// Stay awake action stays reachable without ticking every second.
RowLayout {
    id: root

    signal stayAwakeRequested()
    signal dismissRequested()

    spacing: 10

    M3CookieBadge {
        Layout.alignment: Qt.AlignVCenter
        size: 32
        points: 5
        icon: "mouse"
        containerColor: Appearance.m3colors.m3primaryContainer
        iconColor: Appearance.m3colors.m3onPrimaryContainer
    }

    ColumnLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: 0

        StyledText {
            text: "Activity detected"
            font.pixelSize: 14
            font.weight: 800
            color: Appearance.m3colors.m3onSurface
        }

        StyledText {
            text: "Warning paused"
            font.pixelSize: 11
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }

    Rectangle {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: pausedText.implicitWidth + 16
        implicitHeight: 26
        radius: 13
        color: Appearance.m3colors.m3primaryContainer

        StyledText {
            id: pausedText
            anchors.centerIn: parent
            text: "Paused"
            font.pixelSize: 12
            font.weight: 800
            color: Appearance.m3colors.m3onPrimaryContainer
        }
    }

    M3Button {
        Layout.alignment: Qt.AlignVCenter
        label: "Stay awake"
        icon: "coffee"
        variant: "filled"
        buttonHeight: 36
        iconSize: 16
        labelSize: 12
        onClicked: root.stayAwakeRequested()
    }

    M3IconButton {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 34
        implicitHeight: 34
        iconSize: 17
        icon: "close"
        variant: "tonal"
        label: "Dismiss"
        onClicked: root.dismissRequested()
    }
}
