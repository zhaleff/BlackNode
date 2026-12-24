import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// Reusable M3 Expressive empty state for list panels. Cookie badge, one clear
// sentence and an optional tonal action.
Rectangle {
    id: root

    property string icon: "notifications_none"
    property string title: ""
    property string message: ""
    property string actionLabel: ""
    property string actionIcon: "refresh"

    signal actionRequested()

    implicitHeight: 184
    radius: 24
    color: Appearance.m3colors.m3surfaceContainerLow
    Layout.fillWidth: true
    Layout.fillHeight: true

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - 48
        spacing: 8

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 56
            implicitHeight: 56

            CookieShape {
                anchors.fill: parent
                points: 6
                color: Appearance.withAlpha(Appearance.m3colors.m3primary, 0.18)
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: root.icon
                iconSize: 26
                color: Appearance.m3colors.m3primary
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 2
            text: root.title
            font.pixelSize: 15
            font.weight: 700
            color: Appearance.m3colors.m3onSurface
        }

        StyledText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            text: root.message
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: Appearance.m3colors.m3onSurfaceVariant
            opacity: 0.85
        }

        M3Button {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 2
            visible: root.actionLabel.length > 0
            label: root.actionLabel
            icon: root.actionIcon
            variant: "tonal"
            buttonHeight: 38
            iconSize: 16
            labelSize: 12
            onClicked: root.actionRequested()
        }
    }
}
