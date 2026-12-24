import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Calm placeholder for a section with no entries: cookie badge, one clear
// sentence and the only useful escape hatch (the web UI).
Rectangle {
    id: root

    property string icon: "folder_off"
    property string title: ""
    property string message: ""

    signal openWebUi()

    implicitHeight: 184
    radius: 24
    color: Appearance.m3colors.m3surfaceContainerLow

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - 48
        spacing: 8

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 60
            implicitHeight: 60

            CookieShape {
                anchors.fill: parent
                points: 6
                color: Appearance.withAlpha(Appearance.m3colors.m3primary, 0.18)
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: root.icon
                iconSize: 28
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
            label: "Open Web UI"
            icon: "open_in_new"
            variant: "tonal"
            buttonHeight: 38
            iconSize: 16
            labelSize: 12
            onClicked: root.openWebUi()
        }
    }
}
