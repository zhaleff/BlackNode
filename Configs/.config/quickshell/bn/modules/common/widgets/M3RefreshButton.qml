import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// Refresh icon button that swaps to the M3E loading indicator while busy.
Item {
    id: root

    property string label: "Refresh"
    property string icon: "refresh"
    property bool refreshing: false
    property int buttonSize: 40
    property int indicatorSize: 40
    property bool contained: true

    signal clicked()

    implicitWidth: buttonSize
    implicitHeight: buttonSize

    M3IconButton {
        anchors.fill: parent
        visible: !root.refreshing
        icon: root.icon
        label: root.label
        onClicked: root.clicked()
    }

    M3LoadingIndicator {
        anchors.centerIn: parent
        visible: root.refreshing
        contained: root.contained
        size: root.indicatorSize
        running: root.refreshing
        label: root.label
    }
}
