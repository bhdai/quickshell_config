import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import "LockPower.js" as LockPower

/**
 * Suspend, restart and shutdown, deliberately usable without authenticating: anyone at the machine
 * can already hold the physical power button, so a gate would add no security and would prevent
 * suspending from the lock screen.
 */
RowLayout {
    id: root

    // The action awaiting a confirming press, "" if none. It is not on the Lock singleton because
    // nothing on the unlock path should read it.
    property string pending: ""

    spacing: Appearance.font.pixelSize.normal

    function press(action: string): void {
        const outcome = LockPower.press(action, root.pending);
        root.pending = outcome.pending;

        switch (outcome.invoke) {
        case LockPower.Action.Suspend:
            Session.suspend();
            break;
        case LockPower.Action.Reboot:
            Session.reboot();
            break;
        case LockPower.Action.PowerOff:
            Session.poweroff();
            break;
        }
    }

    Repeater {
        model: LockPower.Actions

        delegate: ColumnLayout {
            id: control

            required property string modelData

            readonly property bool armed: root.pending === control.modelData
            readonly property color foreground: control.armed ? Appearance.colors.colOnErrorContainer : Appearance.colors.colOnLayer2

            Layout.alignment: Qt.AlignVCenter
            spacing: Appearance.font.pixelSize.smallest / 2

            RippleButton {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: Appearance.sizes.lockPowerButton
                implicitHeight: Appearance.sizes.lockPowerButton
                padding: 0
                buttonRadius: Appearance.rounding.full

                colBackground: control.armed ? Appearance.colors.colErrorContainer : Appearance.colors.colLayer2
                colBackgroundHover: control.armed ? Appearance.colors.colErrorContainerHover : Appearance.colors.colLayer2Hover
                colRipple: control.armed ? Appearance.colors.colErrorContainerActive : Appearance.colors.colPrimaryActive

                onClicked: root.press(control.modelData)

                contentItem: Item {
                    Loader {
                        anchors.centerIn: parent
                        active: LockPower.iconSource(control.modelData) !== ""

                        sourceComponent: CustomIcon {
                            width: Appearance.font.pixelSize.hugeass
                            height: Appearance.font.pixelSize.hugeass
                            source: LockPower.iconSource(control.modelData)
                            colorize: true
                            color: control.foreground
                        }
                    }

                    Loader {
                        anchors.centerIn: parent
                        active: LockPower.symbol(control.modelData) !== ""

                        sourceComponent: MaterialSymbol {
                            text: LockPower.symbol(control.modelData)
                            iconSize: Appearance.font.pixelSize.hugeass
                            color: control.foreground
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: LockPower.label(control.modelData, root.pending)
                color: control.armed ? Appearance.colors.colError : Appearance.colors.colOnLayer0
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.font.pixelSize.smaller
            }
        }
    }
}
