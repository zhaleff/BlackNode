import qs.modules.common
import QtQuick

// Tiny live waveform shown while recording.
Row {
    id: root

    property color color: Appearance.m3colors.m3error
    property bool running: true
    property int bars: 5

    spacing: 2

    Repeater {
        model: root.bars

        delegate: Item {
            required property int index

            width: 3
            height: 16

            Rectangle {
                anchors.centerIn: parent
                width: 3
                radius: 1.5
                color: root.color
                height: 5

                SequentialAnimation on height {
                    running: root.running
                    loops: Animation.Infinite
                    PauseAnimation { duration: index * 90 }
                    NumberAnimation {
                        to: 14 - (index % 2) * 3
                        duration: 320
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 5 + (index % 3)
                        duration: 320
                        easing.type: Easing.InOutSine
                    }
                    PauseAnimation { duration: (root.bars - 1 - index) * 90 }
                }
            }
        }
    }
}
