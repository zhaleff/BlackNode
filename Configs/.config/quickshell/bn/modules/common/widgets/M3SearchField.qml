import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Shared M3 search field. Panels own the query, this owns the chrome.
Rectangle {
    id: root

    property string placeholder: "Search"
    property alias text: input.text
    readonly property alias textInput: input
    property var keyHandler: null
    property color containerColor: Appearance.m3colors.m3surfaceContainerHigh
    property int fieldHeight: 48
    property bool outlined: false

    readonly property bool focused: input.activeFocus

    signal accepted()

    implicitHeight: root.fieldHeight
    radius: height / 2
    color: root.outlined
        ? root.focused
            ? Appearance.m3colors.m3surfaceContainerHighest
            : Appearance.m3colors.m3surfaceContainerHigh
        : root.containerColor
    border.width: root.outlined ? 1 : 0
    border.color: root.outlined
        ? root.focused
            ? Appearance.m3colors.m3tertiary
            : Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.35)
        : "transparent"

    Behavior on border.color {
        ColorAnimation {
            duration: 180
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }

    Behavior on color { ColorAnimation { duration: 180 } }

    function forceFocus() {
        input.forceActiveFocus();
    }

    RowLayout {
        anchors {
            fill: parent
            leftMargin: 14
            rightMargin: 6
        }
        spacing: 8

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: "search"
            iconSize: 20
            color: root.outlined && root.focused
                ? Appearance.m3colors.m3tertiary
                : Appearance.m3colors.m3onSurfaceVariant

            Behavior on color {
                ColorAnimation {
                    duration: 180
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.snappy
                }
            }
        }

        TextInput {
            id: input
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            focus: false
            font.family: Appearance.font.family.main
            font.pixelSize: 14
            color: Appearance.m3colors.m3onSurface
            selectionColor: root.outlined && root.focused
                ? Appearance.m3colors.m3tertiary
                : Appearance.m3colors.m3primary
            selectedTextColor: root.outlined && root.focused
                ? Appearance.m3colors.m3onTertiary
                : Appearance.m3colors.m3onPrimary
            onAccepted: root.accepted()
            // Only the generic handler: specific Keys.onDownPressed/onUpPressed
            // would swallow arrows before the panel keymap sees them.
            Keys.onPressed: event => {
                if (root.keyHandler && root.keyHandler(event)) event.accepted = true;
            }

            Accessible.role: Accessible.EditableText
            Accessible.name: root.placeholder

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text.length === 0
                text: root.placeholder
                font: input.font
                color: Appearance.withAlpha(Appearance.m3colors.m3onSurfaceVariant, 0.6)
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            visible: input.text.length > 0
            implicitWidth: 32
            implicitHeight: 32
            iconSize: 18
            icon: "close"
            label: "Clear search"
            onClicked: {
                input.text = "";
                input.forceActiveFocus();
            }
        }
    }
}
