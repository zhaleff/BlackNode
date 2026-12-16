import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:polkit"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    required property var flow
    signal dismiss()

    readonly property string cleanMessage: {
        const message = root.flow?.message ?? "";
        return message.endsWith(".") ? message.slice(0, -1) : message;
    }
    readonly property string prompt: {
        const raw = (root.flow?.inputPrompt ?? "").trim();
        const cleaned = raw.endsWith(":") ? raw.slice(0, -1) : raw;
        return cleaned.length > 0 ? cleaned : (root.passwordVisible ? "Password" : "Response");
    }
    readonly property bool responseRequired: root.flow?.isResponseRequired ?? true
    property bool passwordVisible: false
    readonly property string polkitError: root.flow?.supplementaryIsError
        ? (root.flow?.supplementaryMessage ?? "")
        : ""
    property string localError: ""
    property bool closing: false

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
        exitAnim.start();
    }

    function submit() {
        if (!root.flow || !root.responseRequired) return;
        if (inputField.text.length === 0) {
            inputField.forceActiveFocus();
            return;
        }
        root.localError = "";
        root.flow.submit(inputField.text);
        inputField.text = "";
    }

    Component.onCompleted: {
        inputField.forceActiveFocus();
        intro.start();
    }

    Connections {
        target: root.flow

        function onAuthenticationFailed() {
            root.localError = "Incorrect password. Try again.";
            shakeAnim.restart();
            inputField.text = "";
            inputField.forceActiveFocus();
        }

        function onIsResponseRequiredChanged() {
            if (root.flow?.isResponseRequired) inputField.forceActiveFocus();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.5)
    }

    Item {
        id: keyCatcher
        anchors.fill: parent

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.requestClose();
                event.accepted = true;
            }
        }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 420)
        height: content.implicitHeight + 48
        radius: 28
        color: Appearance.m3colors.m3surface
        border.width: 1
        border.color: Qt.rgba(
            Appearance.colors.colOutlineVariant.r,
            Appearance.colors.colOutlineVariant.g,
            Appearance.colors.colOutlineVariant.b,
            0.4
        )
        opacity: 0
        scale: 0.92
        transform: [
            Translate {
                id: cardShift
                y: 24
            },
            Translate {
                id: shake
                x: 0
            }
        ]

        StyledRectangularShadow {
            target: card
        }

        ParallelAnimation {
            id: intro
            NumberAnimation {
                target: card
                property: "opacity"
                to: 1
                duration: 150
            }
            NumberAnimation {
                target: card
                property: "scale"
                to: 1
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
            NumberAnimation {
                target: cardShift
                property: "y"
                to: 0
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
        }

        ParallelAnimation {
            id: exitAnim
            NumberAnimation {
                target: card
                property: "opacity"
                to: 0
                duration: 120
            }
            NumberAnimation {
                target: card
                property: "scale"
                to: 0.96
                duration: 140
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
            onFinished: root.dismiss()
        }

        SequentialAnimation {
            id: shakeAnim
            NumberAnimation { target: shake; property: "x"; to: 8; duration: 45 }
            NumberAnimation { target: shake; property: "x"; to: -8; duration: 75 }
            NumberAnimation { target: shake; property: "x"; to: 5; duration: 60 }
            NumberAnimation { target: shake; property: "x"; to: 0; duration: 55 }
        }

        ColumnLayout {
            id: content
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 24
            }
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Rectangle {
                    implicitWidth: 52
                    implicitHeight: 52
                    radius: height / 2
                    color: Appearance.m3colors.m3primaryContainer

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "lock"
                        iconSize: 24
                        color: Appearance.m3colors.m3onPrimaryContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    StyledText {
                        text: "Authentication required"
                        font.pixelSize: 21
                        font.weight: Font.DemiBold
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: "Administrator privileges"
                        font.pixelSize: 13
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: root.cleanMessage
                font.pixelSize: 14
                lineHeight: 1.15
                wrapMode: Text.Wrap
                color: Qt.rgba(
                    Appearance.m3colors.m3onSurfaceVariant.r,
                    Appearance.m3colors.m3onSurfaceVariant.g,
                    Appearance.m3colors.m3onSurfaceVariant.b,
                    0.92
                )
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 56
                radius: 16
                color: Appearance.m3colors.m3surfaceContainerHigh
                border.width: inputField.activeFocus ? 2 : 1
                border.color: root.localError.length > 0 || root.polkitError.length > 0
                    ? Appearance.m3colors.m3error
                    : inputField.activeFocus
                        ? Appearance.m3colors.m3primary
                        : Qt.rgba(
                            Appearance.colors.colOutlineVariant.r,
                            Appearance.colors.colOutlineVariant.g,
                            Appearance.colors.colOutlineVariant.b,
                            0.5
                        )

                Behavior on border.color {
                    ColorAnimation { duration: 120 }
                }

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 16
                        rightMargin: 6
                    }
                    spacing: 10

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        text: "key"
                        iconSize: 20
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    TextInput {
                        id: inputField
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        enabled: root.responseRequired
                        clip: true
                        font.family: Appearance.font.family.main
                        font.pixelSize: 15
                        color: Appearance.m3colors.m3onSurface
                        selectionColor: Appearance.m3colors.m3primary
                        selectedTextColor: Appearance.m3colors.m3onPrimary
                        echoMode: root.passwordVisible ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "•"
                        passwordMaskDelay: 400
                        onAccepted: root.submit()
                        Keys.onEscapePressed: root.requestClose()

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: inputField.text.length === 0
                            text: root.prompt
                            font: inputField.font
                            color: Qt.rgba(
                                Appearance.m3colors.m3onSurfaceVariant.r,
                                Appearance.m3colors.m3onSurfaceVariant.g,
                                Appearance.m3colors.m3onSurfaceVariant.b,
                                0.6
                            )
                        }
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 36
                        implicitHeight: 36
                        radius: height / 2
                        color: eyeHover.hovered
                            ? Qt.rgba(
                                Appearance.m3colors.m3primary.r,
                                Appearance.m3colors.m3primary.g,
                                Appearance.m3colors.m3primary.b,
                                0.1
                            )
                            : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: 120 }
                        }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: root.passwordVisible ? "visibility_off" : "visibility"
                            iconSize: 18
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }

                        HoverHandler {
                            id: eyeHover
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.passwordVisible = !root.passwordVisible;
                                inputField.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.localError.length > 0 || root.polkitError.length > 0
                spacing: 6

                MaterialSymbol {
                    text: "error"
                    iconSize: 16
                    color: Appearance.m3colors.m3error
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.polkitError.length > 0 ? root.polkitError : root.localError
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3error
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Item { Layout.fillWidth: true }

                DialogButton {
                    label: "Cancel"
                    onClicked: root.requestClose()
                }

                DialogButton {
                    label: "Authenticate"
                    icon: "lock_open"
                    filled: true
                    enabled: root.responseRequired
                    onClicked: root.submit()
                }
            }
        }
    }

    component DialogButton: Rectangle {
        id: button
        property string label
        property string icon
        property bool filled: false
        enabled: true
        signal clicked()

        implicitWidth: buttonRow.implicitWidth + 40
        implicitHeight: 44
        radius: height / 2
        opacity: enabled ? 1 : 0.45
        color: filled
            ? Appearance.m3colors.m3primary
            : buttonHover.hovered
                ? Appearance.m3colors.m3surfaceContainerHigh
                : "transparent"
        border.width: filled ? 0 : 1
        border.color: Qt.rgba(
            Appearance.colors.colOutlineVariant.r,
            Appearance.colors.colOutlineVariant.g,
            Appearance.colors.colOutlineVariant.b,
            0.55
        )
        scale: buttonMouse.pressed ? 0.96 : 1

        Behavior on color {
            ColorAnimation { duration: 120 }
        }
        Behavior on scale {
            NumberAnimation { duration: 100 }
        }

        Row {
            id: buttonRow
            anchors.centerIn: parent
            spacing: 7

            MaterialSymbol {
                anchors.verticalCenter: parent.verticalCenter
                visible: button.icon && button.icon.length > 0
                text: button.icon
                iconSize: 17
                color: button.filled
                    ? Appearance.m3colors.m3onPrimary
                    : Appearance.m3colors.m3onSurface
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: button.label
                font.pixelSize: 13
                font.weight: 600
                color: button.filled
                    ? Appearance.m3colors.m3onPrimary
                    : Appearance.m3colors.m3onSurface
            }
        }

        HoverHandler {
            id: buttonHover
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            cursorShape: button.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (button.enabled) button.clicked();
            }
        }
    }
}
