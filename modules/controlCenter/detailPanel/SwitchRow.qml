import qs.modules.common
import qs.modules.common.widgets
import QtQuick

/**
 * A label with a switch, where pressing anywhere on the row presses the switch. It holds no
 * state: `toggled()` asks the owner to change what `checked` reads.
 */
Item {
    id: root

    property string label
    property bool checked: false
    property color colBackground: Appearance.colors.colLayer1

    // Set by CardGroup.
    property alias topLeftRadius: body.topLeftRadius
    property alias topRightRadius: body.topRightRadius
    property alias bottomLeftRadius: body.bottomLeftRadius
    property alias bottomRightRadius: body.bottomRightRadius

    signal toggled

    implicitHeight: 56

    RippleButton {
        id: body

        anchors.fill: parent
        padding: 0
        buttonRadius: Appearance.rounding.normal
        colBackground: root.colBackground
        colBackgroundHover: Appearance.colors.colLayer1Hover
        colRipple: Appearance.colors.colPrimary

        onClicked: root.toggled()

        contentItem: Item {
            Text {
                anchors {
                    left: parent.left
                    leftMargin: 16
                    right: parent.right
                    rightMargin: 16 + switchControl.width + 12
                    verticalCenter: parent.verticalCenter
                }
                text: root.label
                color: Appearance.colors.colOnLayer1
                font.pixelSize: Appearance.font.pixelSize.normal
                elide: Text.ElideRight
            }
        }
    }

    // Outside the row's button and after it, so that dragging the handle works. Inside the
    // button's content item, the button's own mouse area could take the press.
    StyledSwitch {
        id: switchControl

        anchors {
            right: parent.right
            rightMargin: 16
            verticalCenter: parent.verticalCenter
        }
        checked: root.checked
        onToggled: root.toggled()
    }
}
