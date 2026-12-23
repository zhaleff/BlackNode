import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// M3E slider: thick track split around a vertical handle, with a stop
// indicator at the end.
Item {
    id: slider

    property real value: 0
    property string leftText: ""
    property string rightText: ""
    signal seek(real fraction)

    implicitHeight: 34

    ColumnLayout {
        anchors.fill: parent
        spacing: 2

        Item {
            id: trackArea
            Layout.fillWidth: true
            Layout.preferredHeight: 24

            readonly property real handleX: 4 + Math.max(0, Math.min(1, value)) * (width - 8)

            Rectangle {
                x: 0
                y: (trackArea.height - height) / 2
                width: Math.max(0, trackArea.handleX - 4)
                height: 9
                radius: height / 2
                color: Appearance.m3colors.m3primary
            }

            Rectangle {
                x: trackArea.handleX + 4
                y: (trackArea.height - height) / 2
                width: Math.max(0, trackArea.width - x - 6)
                height: 9
                radius: height / 2
                color: Appearance.m3colors.m3surfaceContainerHighest
            }

            Rectangle {
                x: trackArea.width - 4
                y: (trackArea.height - 4) / 2
                width: 4
                height: 4
                radius: 2
                color: Appearance.m3colors.m3primary
            }

            Rectangle {
                x: trackArea.handleX - 2
                y: (trackArea.height - 24) / 2
                width: 4
                height: 24
                radius: 2
                color: Appearance.m3colors.m3primary
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: mouse => slider.seek(Math.max(0, Math.min(1, mouse.x / width)))
                onPositionChanged: mouse => {
                    if (pressed) slider.seek(Math.max(0, Math.min(1, mouse.x / width)));
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                text: slider.leftText
                font.pixelSize: 10
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            Item { Layout.fillWidth: true }

            StyledText {
                text: slider.rightText
                font.pixelSize: 10
                color: Appearance.m3colors.m3onSurfaceVariant
            }
        }
    }
}
