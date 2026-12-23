import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// One expressive list row in the welcome pages.
ExpressiveListItem {
    id: row

    required property var entry

    interactive: false
    padding: 10

    RowLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 10

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: row.entry.icon
            iconSize: 18
            color: Appearance.m3colors.m3primary
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            StyledText {
                Layout.fillWidth: true
                text: row.entry.title
                font.pixelSize: 12
                font.weight: 600
                elide: Text.ElideRight
                color: Appearance.m3colors.m3onSurface
            }

            StyledText {
                Layout.fillWidth: true
                text: row.entry.text
                font.pixelSize: 10
                lineHeight: 1.25
                wrapMode: Text.Wrap
                maximumLineCount: 1
                elide: Text.ElideRight
                color: Appearance.m3colors.m3onSurfaceVariant
            }
        }
    }
}
