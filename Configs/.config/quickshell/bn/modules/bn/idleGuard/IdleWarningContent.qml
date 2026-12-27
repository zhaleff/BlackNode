import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Active idle warning: real countdown to the hypridle lock, with dim status
// and the Stay awake / Lock / Dismiss actions.
RowLayout {
    id: root

    required property string countdownLabel
    required property int dimLeft

    signal stayAwakeRequested()
    signal lockRequested()
    signal dismissRequested()

    spacing: 12

    M3CookieBadge {
        Layout.alignment: Qt.AlignVCenter
        size: 36
        points: 6
        icon: "visibility"
        containerColor: Appearance.m3colors.m3tertiaryContainer
        iconColor: Appearance.m3colors.m3onTertiaryContainer
    }

    ColumnLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: 0

        StyledText {
            text: "Still there?"
            font.pixelSize: 14
            font.weight: 800
            color: Appearance.m3colors.m3onSurface
        }

        StyledText {
            text: root.dimLeft > 0
                ? `Dimming in ${root.dimLeft}s`
                : "Screen dimmed · locking soon"
            font.pixelSize: 11
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }

    Rectangle {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: countdownText.implicitWidth + 20
        implicitHeight: 28
        radius: 14
        color: Appearance.m3colors.m3tertiaryContainer

        StyledText {
            id: countdownText
            anchors.centerIn: parent
            text: root.countdownLabel
            font.pixelSize: 12
            font.weight: 800
            color: Appearance.m3colors.m3onTertiaryContainer
        }
    }

    M3Button {
        Layout.alignment: Qt.AlignVCenter
        label: "Stay awake"
        icon: "coffee"
        variant: "filled"
        buttonHeight: 38
        iconSize: 16
        labelSize: 12
        onClicked: root.stayAwakeRequested()
    }

    M3IconButton {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 36
        implicitHeight: 36
        iconSize: 18
        icon: "lock"
        variant: "tonal"
        label: "Lock now"
        onClicked: root.lockRequested()
    }

    M3IconButton {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 36
        implicitHeight: 36
        iconSize: 18
        icon: "close"
        variant: "tonal"
        label: "Dismiss"
        onClicked: root.dismissRequested()
    }
}
