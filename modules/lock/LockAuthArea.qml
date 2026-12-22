import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import "LockAuth.js" as LockAuth

/**
 * The password prompt: the field, its confirm control and a line of feedback. A mistyped password,
 * a lockout and a service failure each look different, because each asks something different of the
 * user.
 *
 * It reads no singleton, only properties, and reports through signals. That keeps the view layer's
 * reach in LockSurface and lets a test drive every state without PAM.
 */
Column {
    id: root

    property string prompt: ""
    property bool echo: false

    // False while a result is in flight and when there is no armed conversation.
    property bool inputAvailable: false
    property bool authenticating: false

    property string message: ""
    property string messageRole: LockAuth.Role.None

    // How many dots to show while a response is in flight, when the password itself is already gone.
    property int maskedLength: 0

    property alias text: input.text
    property alias cursorPosition: input.cursorPosition
    readonly property bool inputFocused: input.activeFocus

    readonly property string authState: LockAuth.fieldState(root.authenticating, root.messageRole, input.text.length > 0)
    readonly property var treatment: LockAuth.treatment(root.authState)

    signal submitted

    // Forwarded synchronously, so the handler can still accept the event.
    signal keyPressed(var event)

    function restoreFocus(): void {
        input.forceActiveFocus();
    }

    // Material 3 has no warning role, and tertiary is the only other accent derived from the palette.
    function toneColor(tone: string): color {
        switch (tone) {
        case LockAuth.Tone.Progress:
            return Appearance.colors.colPrimary;
        case LockAuth.Tone.Warning:
            return Appearance.colors.colTertiary;
        case LockAuth.Tone.Error:
        case LockAuth.Tone.Unavailable:
            return Appearance.colors.colError;
        default:
            return Appearance.colors.colOnSurfaceVariant;
        }
    }

    // Rejection and service failure share a colour, so the fill is what tells them apart.
    function toneFill(tone: string): color {
        if (!LockAuth.treatment(root.authState).filled)
            return Appearance.colors.colLayer1;

        return tone === LockAuth.Tone.Warning ? Appearance.colors.colTertiaryContainer : Appearance.colors.colErrorContainer;
    }

    spacing: Appearance.font.pixelSize.small

    onInputAvailableChanged: if (root.inputAvailable)
        root.restoreFocus()

    // Not read from the `treatment` binding, which depends on the same change and may not have been
    // re-evaluated yet.
    onAuthStateChanged: if (LockAuth.treatment(root.authState).shake)
        shake.restart()

    Component.onCompleted: root.restoreFocus()

    Rectangle {
        id: field

        readonly property real shakeDistance: 7

        width: parent.width
        implicitHeight: Appearance.sizes.lockPasswordField
        radius: Appearance.rounding.full
        color: root.toneFill(root.treatment.tone)
        border.width: 1
        border.color: root.treatment.tone === LockAuth.Tone.Neutral ? (input.activeFocus ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant) : root.toneColor(root.treatment.tone)

        transform: Translate {
            id: shakeOffset
        }

        Behavior on color {
            ColorAnimation {
                duration: Appearance.animation.elementMove.duration
                easing.type: Appearance.animation.elementMove.type
            }
        }

        Behavior on border.color {
            ColorAnimation {
                duration: Appearance.animation.elementMove.duration
                easing.type: Appearance.animation.elementMove.type
            }
        }

        SequentialAnimation {
            id: shake

            NumberAnimation {
                target: shakeOffset
                property: "x"
                to: -field.shakeDistance
                duration: Appearance.animation.elementMoveFast.duration
            }
            NumberAnimation {
                target: shakeOffset
                property: "x"
                to: field.shakeDistance
                duration: Appearance.animation.elementMoveFast.duration
            }
            NumberAnimation {
                target: shakeOffset
                property: "x"
                to: 0
                duration: Appearance.animation.elementMoveFast.duration
            }
        }

        // Reset on stop, because the icon turns back into an arrow and would stay at an angle.
        NumberAnimation {
            target: confirmIcon
            property: "rotation"
            from: 0
            to: 360
            loops: Animation.Infinite
            duration: Appearance.animation.elementMoveSlow.duration * 2
            running: root.treatment.spin
            onRunningChanged: if (!running)
                confirmIcon.rotation = 0
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Appearance.font.pixelSize.normal
            anchors.rightMargin: Appearance.font.pixelSize.smallest / 2
            spacing: Appearance.font.pixelSize.smaller

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: root.treatment.fieldIcon
                iconSize: Appearance.font.pixelSize.hugeass
                color: root.toneColor(root.treatment.tone)
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                TextInput {
                    id: input

                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    enabled: root.inputAvailable
                    focus: true
                    // Replaced by the mask below while a response is in flight.
                    visible: !root.authenticating
                    echoMode: root.echo ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "•"
                    color: Appearance.colors.colOnLayer0
                    selectByMouse: true
                    selectedTextColor: Appearance.m3colors.m3onSecondaryContainer
                    selectionColor: Appearance.m3colors.m3secondaryContainer
                    font.family: Appearance.font.family.main
                    font.pixelSize: Appearance.font.pixelSize.normal

                    // An empty submission would spend one of the account's failure-counter attempts, so a few
                    // stray Returns could lock the account.
                    onAccepted: if (input.text.length > 0)
                        root.submitted()

                    Keys.onPressed: event => root.keyPressed(event)
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: !root.authenticating && input.text.length === 0
                    text: root.prompt
                    color: Appearance.colors.colSubtext
                    font.family: input.font.family
                    font.pixelSize: input.font.pixelSize
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: root.authenticating
                    text: "•".repeat(root.maskedLength)
                    color: Appearance.colors.colOnLayer0
                    font.family: input.font.family
                    font.pixelSize: input.font.pixelSize
                }
            }

            RippleButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: field.implicitHeight - Appearance.font.pixelSize.smallest
                implicitHeight: field.implicitHeight - Appearance.font.pixelSize.smallest
                padding: 0
                buttonRadius: Appearance.rounding.full
                enabled: root.inputAvailable && input.text.length > 0

                colBackground: Appearance.colors.colPrimary
                colBackgroundHover: Appearance.colors.colPrimaryHover
                colRipple: Appearance.colors.colPrimaryActive

                onClicked: root.submitted()

                contentItem: MaterialSymbol {
                    id: confirmIcon

                    text: root.treatment.submitIcon
                    iconSize: Appearance.font.pixelSize.huge
                    color: Appearance.colors.colOnPrimary
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }

    // The icon is placed against the text rather than laid out beside it: a row would centre the text
    // and leave the icon at the edge of the field.
    Item {
        readonly property real statusSpacing: Appearance.font.pixelSize.smallest / 2

        width: parent.width
        implicitHeight: statusText.height

        Text {
            id: statusText

            anchors.horizontalCenter: parent.horizontalCenter
            // Leaves room for the icon on both sides, so a long lockout message wraps clear of it.
            width: parent.width - 2 * (statusIcon.width + parent.statusSpacing)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap

            // The message outranks the state's own copy, except in flight, when it is about the
            // previous attempt.
            text: root.authenticating || root.message === "" ? root.treatment.copy : root.message
            color: root.toneColor(root.treatment.tone)
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.small
        }

        MaterialSymbol {
            id: statusIcon

            // The text's box is wider than its content whenever the sentence is short.
            x: statusText.x + (statusText.width - statusText.contentWidth) / 2 - width - parent.statusSpacing
            anchors.verticalCenter: statusText.verticalCenter

            text: root.treatment.statusIcon
            iconSize: Appearance.font.pixelSize.large
            color: root.toneColor(root.treatment.tone)
        }
    }
}
