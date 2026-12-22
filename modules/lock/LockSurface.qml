import QtQuick
import Quickshell.Wayland
import qs.modules.common
import qs.services
import "LockReveal.js" as LockReveal

/**
 * The lock screen. It holds no reference to the WlSessionLock, so nothing here can set `locked`:
 * it reads `Lock` and calls `Lock.submit()`.
 *
 * At rest it shows a large clock and the profile. Typing or clicking reveals the authentication
 * area, and Escape from an empty field reverses that.
 */
WlSessionLockSurface {
    id: root

    // Appearance.colors.colLayer0 is translucent, which on a lock surface would show the desktop.
    color: Appearance.m3colors.m3background

    readonly property bool revealed: Lock.authRevealed

    // Vertical positions as fractions of the surface height.
    readonly property real clockCenterFraction: root.revealed ? 0.25 : 0.46
    readonly property real profileTopFraction: root.revealed ? 0.56 : 0.78
    readonly property real authCenterFraction: 0.72

    // The entrance needs no hook beyond construction, because the surface is constructed when the lock
    // is raised.
    property real entranceScale: 0.9
    property real entranceOpacity: 0

    Component.onCompleted: {
        root.entranceScale = 1;
        root.entranceOpacity = 1;
    }

    Behavior on entranceScale {
        NumberAnimation {
            duration: Appearance.animation.compositionTravel.duration
            easing.type: Appearance.animation.compositionTravel.type
            easing.bezierCurve: Appearance.animation.compositionTravel.bezierCurve
        }
    }

    Behavior on entranceOpacity {
        NumberAnimation {
            duration: Appearance.animation.compositionTravel.duration
            easing.type: Appearance.animation.compositionTravel.type
            easing.bezierCurve: Appearance.animation.compositionTravel.bezierCurve
        }
    }

    // Outside the entrance on purpose: this is the opaque backstop, and fading or scaling it in would
    // show the unlocked session while the animation ran.
    LockBackground {
        anchors.fill: parent
        source: Wallpaper.forMonitor(root.screen.name)
    }

    Item {
        anchors.fill: parent

        opacity: root.entranceOpacity
        scale: root.entranceScale

        LockStatusCluster {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Appearance.font.pixelSize.hugeass
        }

        LockClock {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * root.clockCenterFraction - height / 2

            availableWidth: parent.width

            // `scale` is about the item's centre, so positioning by the unscaled height still puts the
            // visual centre on the fraction above.
            scale: root.revealed ? 0.58 : 1

            Behavior on y {
                NumberAnimation {
                    duration: Appearance.animation.compositionTravel.duration
                    easing.type: Appearance.animation.compositionTravel.type
                    easing.bezierCurve: Appearance.animation.compositionTravel.bezierCurve
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: Appearance.animation.compositionTravel.duration
                    easing.type: Appearance.animation.compositionTravel.type
                    easing.bezierCurve: Appearance.animation.compositionTravel.bezierCurve
                }
            }
        }

        LockProfile {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * root.profileTopFraction
            detailsVisible: !root.revealed

            Behavior on y {
                NumberAnimation {
                    duration: Appearance.animation.compositionTravel.duration
                    easing.type: Appearance.animation.compositionTravel.type
                    easing.bezierCurve: Appearance.animation.compositionTravel.bezierCurve
                }
            }
        }

        Item {
            anchors.fill: parent

            opacity: root.revealed ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animation.compositionAppear.duration
                    easing.type: Appearance.animation.compositionAppear.type
                    easing.bezierCurve: Appearance.animation.compositionAppear.bezierCurve
                }
            }

            // A transform rather than an offset in `y`, or a message growing the prompt would animate
            // like a reveal.
            transform: Translate {
                y: root.revealed ? 0 : Appearance.sizes.lockRevealRise

                Behavior on y {
                    NumberAnimation {
                        duration: Appearance.animation.compositionAppear.riseDuration
                        easing.type: Appearance.animation.compositionAppear.type
                        easing.bezierCurve: Appearance.animation.compositionAppear.bezierCurve
                    }
                }
            }

            LockAuthArea {
                id: authArea

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * root.authCenterFraction - height / 2
                width: Appearance.sizes.searchWidth

                prompt: Lock.prompt
                echo: Lock.echoResponse
                inputAvailable: Lock.acceptingInput
                authenticating: Lock.authenticating
                message: Lock.message
                messageRole: Lock.messageRole
                maskedLength: Lock.submittedLength

                onSubmitted: Lock.submit()

                // The singleton's password is the source of truth, so a second output's field shows what
                // is typed on the first.
                onTextChanged: if (Lock.password !== authArea.text)
                    Lock.password = authArea.text

                // The prompt holds the keyboard focus even at rest, so the keystroke that reveals it is
                // also typed into it.
                onKeyPressed: event => {
                    const action = LockReveal.keyAction(root.revealed, event.text, event.key === Qt.Key_Escape, Lock.password.length === 0);
                    switch (action) {
                    case LockReveal.Action.Reveal:
                        Lock.authRevealed = true;
                        break;
                    case LockReveal.Action.ClearPassword:
                        Lock.password = "";
                        event.accepted = true;
                        break;
                    case LockReveal.Action.Rest:
                        Lock.authRevealed = false;
                        event.accepted = true;
                        break;
                    }
                }

                Connections {
                    target: Lock

                    function onPasswordChanged() {
                        if (authArea.text !== Lock.password) {
                            authArea.text = Lock.password;
                            authArea.cursorPosition = authArea.text.length;
                        }
                    }
                }
            }

            // Feedback rather than a control: the reader is armed for the whole lock and can win while
            // this is not on screen.
            LockFingerprint {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: authArea.bottom
                anchors.topMargin: Appearance.font.pixelSize.smaller

                phase: Lock.fingerprintState
            }
        }

        LockPowerControls {
            id: powerControls

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Appearance.font.pixelSize.hugeass

            opacity: root.revealed ? 1 : 0
            // An invisible control would still take the press that is supposed to open the prompt.
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animation.compositionAppear.duration
                    easing.type: Appearance.animation.compositionAppear.type
                    easing.bezierCurve: Appearance.animation.compositionAppear.bezierCurve
                }
            }

            transform: Translate {
                y: root.revealed ? 0 : Appearance.sizes.lockRevealRise

                Behavior on y {
                    NumberAnimation {
                        duration: Appearance.animation.compositionAppear.riseDuration
                        easing.type: Appearance.animation.compositionAppear.type
                        easing.bezierCurve: Appearance.animation.compositionAppear.bezierCurve
                    }
                }
            }

            // Without this, a shutdown armed and then dismissed would still be armed at the next
            // reveal.
            Connections {
                target: root

                function onRevealedChanged(): void {
                    if (!root.revealed)
                        powerControls.pending = "";
                }
            }
        }

        // Above the composition, so that a click anywhere at rest opens the prompt. Once it is open,
        // presses pass through to the controls below.
        MouseArea {
            anchors.fill: parent

            // Only while there is focus to restore, so that this does not block the power controls'
            // own hover feedback.
            hoverEnabled: Lock.acceptingInput && !authArea.inputFocused

            onPositionChanged: authArea.restoreFocus()

            onPressed: mouse => {
                // Read before the reveal: otherwise the press that opens the prompt could also land on
                // the confirm control appearing under it.
                mouse.accepted = !root.revealed;

                Lock.authRevealed = true;
                authArea.restoreFocus();
            }
        }
    }
}
