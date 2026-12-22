import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

/**
 * A round icon button with its label beneath, for actions that take effect immediately. An
 * action that opens another window belongs in the page's header instead.
 */
ColumnLayout {
    id: root

    property string symbol
    property string label

    signal triggered

    spacing: 6

    RippleButton {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 56
        implicitHeight: 56
        padding: 0
        buttonRadius: Appearance.rounding.full
        colBackground: Appearance.colors.colSecondaryContainer
        colBackgroundHover: Appearance.colors.colSecondaryContainerHover
        colRipple: Appearance.colors.colPrimary

        onClicked: root.triggered()

        contentItem: MaterialSymbol {
            text: root.symbol
            iconSize: 24
            color: Appearance.colors.colOnSecondaryContainer
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    Text {
        Layout.alignment: Qt.AlignHCenter
        text: root.label
        color: Appearance.colors.colOnLayer0
        font.pixelSize: Appearance.font.pixelSize.smaller
    }
}
