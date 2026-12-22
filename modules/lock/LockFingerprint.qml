import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import "LockFingerprint.js" as LockFingerprint

/**
 * The fingerprint chip under the password prompt.
 *
 * It has its own feedback line because the password message area is the only place an account
 * lockout is shown, and a failed touch must not replace that message.
 *
 * There is no scanning state, because only the module's translated messages would report one, and
 * no success state, because the grant destroys the surface first.
 */
Item {
    id: root

    // A LockLogic.Fingerprint value, mirrored by LockFingerprint.Phase.
    property string phase: LockFingerprint.Phase.Absent

    readonly property var treatment: LockFingerprint.treatment(root.phase)

    implicitWidth: chip.implicitWidth
    implicitHeight: Appearance.sizes.lockFingerprintChip

    function toneText(tone: string): color {
        return tone === LockFingerprint.Tone.Error ? Appearance.colors.colError : Appearance.colors.colOnLayer0;
    }

    function toneIcon(tone: string): color {
        return tone === LockFingerprint.Tone.Error ? Appearance.colors.colError : Appearance.colors.colPrimary;
    }

    function toneBorder(tone: string): color {
        return tone === LockFingerprint.Tone.Error ? Appearance.colors.colError : ColorUtils.applyAlpha(Appearance.colors.colPrimary, 0.3);
    }

    // Not read from the `treatment` binding, which depends on the same change and may not have been
    // re-evaluated yet.
    onPhaseChanged: if (LockFingerprint.treatment(root.phase).shake)
        shake.restart()

    Rectangle {
        id: chip

        readonly property real travel: 7

        anchors.centerIn: parent
        implicitWidth: line.implicitWidth + 2 * Appearance.font.pixelSize.small
        implicitHeight: Appearance.sizes.lockFingerprintChip
        radius: Appearance.rounding.full

        color: ColorUtils.applyAlpha(Appearance.colors.colLayer1, 0.56)
        border.width: 1
        border.color: root.toneBorder(root.treatment.tone)

        // Faded rather than removed, so that the layout does not move when the reader stops during a
        // lock.
        opacity: root.treatment.visible ? 1 : 0

        transform: Translate {
            id: offset

            y: root.treatment.visible ? 0 : chip.travel
        }

        Behavior on opacity {
            NumberAnimation {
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
                target: offset
                property: "x"
                to: -chip.travel
                duration: Appearance.animation.elementMoveFast.duration
            }
            NumberAnimation {
                target: offset
                property: "x"
                to: chip.travel
                duration: Appearance.animation.elementMoveFast.duration
            }
            NumberAnimation {
                target: offset
                property: "x"
                to: 0
                duration: Appearance.animation.elementMoveFast.duration
            }
        }

        // A Row sets only `x`, so the taller icon would hang above the row's own box and shift the
        // content up.
        RowLayout {
            id: line

            anchors.centerIn: parent
            spacing: Appearance.font.pixelSize.smallest

            CustomIcon {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: Appearance.font.pixelSize.hugeass
                Layout.preferredHeight: Appearance.font.pixelSize.hugeass

                source: "auth-fingerprint-symbolic"
                colorize: true
                color: root.toneIcon(root.treatment.tone)
            }

            Text {
                Layout.alignment: Qt.AlignVCenter

                text: root.treatment.copy
                color: root.toneText(root.treatment.tone)
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.font.pixelSize.small

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.animation.elementMove.duration
                        easing.type: Appearance.animation.elementMove.type
                    }
                }
            }
        }
    }
}
