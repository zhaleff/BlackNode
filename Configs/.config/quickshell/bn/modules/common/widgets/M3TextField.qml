import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// M3 filled text field with a persistent label.
Item {
    id: root

    property string label: ""
    property string placeholder: ""
    property alias text: input.text
    property string errorText: ""
    property int maxLength: 0
    property bool showCounter: false
    property int echoMode: TextInput.Normal
    property string trailingIcon: ""

    signal accepted()
    signal trailingIconClicked()

    implicitHeight: column.implicitHeight

    function forceFocus() {
        input.forceActiveFocus();
    }

    ColumnLayout {
        id: column
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            StyledText {
                Layout.fillWidth: true
                visible: root.label.length > 0
                text: root.label
                font.pixelSize: 11
                font.weight: 600
                font.letterSpacing: 0.4
                color: root.errorText.length > 0
                    ? Appearance.m3colors.m3error
                    : Appearance.m3colors.m3onSurfaceVariant
            }

            StyledText {
                visible: root.showCounter && root.maxLength > 0
                text: `${input.text.length}/${root.maxLength}`
                font.pixelSize: 10
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: 0.7
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 52
            radius: 16
            color: Appearance.m3colors.m3surfaceContainerHighest
            border.width: input.activeFocus || root.errorText.length > 0 ? 2 : 0
            border.color: root.errorText.length > 0
                ? Appearance.m3colors.m3error
                : Appearance.m3colors.m3primary

            Behavior on border.color {
                ColorAnimation { duration: 120 }
            }

            TextInput {
                id: input
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    leftMargin: 14
                    rightMargin: root.trailingIcon.length > 0 ? 44 : 14
                }
                clip: true
                echoMode: root.echoMode
                maximumLength: root.maxLength > 0 ? root.maxLength : 32767
                font.family: Appearance.font.family.main
                font.pixelSize: 14
                color: Appearance.m3colors.m3onSurface
                selectionColor: Appearance.m3colors.m3primary
                selectedTextColor: Appearance.m3colors.m3onPrimary
                onAccepted: root.accepted()

                Accessible.role: Accessible.EditableText
                Accessible.name: root.label.length > 0 ? root.label : root.placeholder

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text.length === 0
                    text: root.placeholder
                    font: input.font
                    color: Appearance.withAlpha(Appearance.m3colors.m3onSurfaceVariant, 0.6)
                }
            }

            MaterialSymbol {
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    rightMargin: 12
                }
                visible: root.trailingIcon.length > 0
                text: root.trailingIcon
                iconSize: 18
                color: Appearance.m3colors.m3onSurfaceVariant

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.trailingIconClicked()
                }
            }
        }
    }
}
