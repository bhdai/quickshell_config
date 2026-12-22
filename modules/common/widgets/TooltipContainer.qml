import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import qs.modules.common

/**
 * The Material 3 tooltip's appearance, without a trigger or placement. Use it directly where
 * something other than hover decides visibility.
 *
 * A rich container's shadow is drawn outside its bounds, so the host must leave `shadowMargin`
 * of room around it.
 */
Item {
    id: root

    enum Variant {
        Plain,
        Rich
    }

    property int variant: TooltipContainer.Variant.Plain
    property string text: ""
    /// Rich only, and optional.
    property string subhead: ""

    /**
     * Rendered instead of `subhead` and `text`. It must not be interactive, because a tooltip
     * closes as soon as the pointer leaves its anchor. It sizes itself, so the caller must respect
     * Material 3's 320px limit for rich tooltips.
     */
    property Component contentComponent: null

    readonly property bool rich: root.variant === TooltipContainer.Variant.Rich
    readonly property bool custom: root.contentComponent !== null
    readonly property real shadowMargin: root.rich ? Appearance.sizes.elevationMargin : 0

    implicitWidth: card.width
    implicitHeight: card.height

    Loader {
        // Material 3 gives plain tooltips no elevation.
        active: root.rich
        anchors.fill: card
        sourceComponent: DropShadow {
            source: card
            horizontalOffset: 0
            verticalOffset: 2
            radius: 6
            samples: 13
            color: Appearance.colors.colShadow
        }
    }

    Rectangle {
        id: card

        readonly property real horizontalPadding: root.rich ? 16 : 8
        readonly property real topPadding: root.rich ? 12 : 4
        readonly property real bottomPadding: root.rich ? 8 : 4
        readonly property real maxWidth: root.rich ? 320 : 200

        readonly property Item body: root.custom ? customContent : content

        width: Math.max(root.rich ? 0 : 40, body.width + horizontalPadding * 2)
        height: Math.max(root.rich ? 0 : 24, body.implicitHeight + topPadding + bottomPadding)

        color: root.rich ? Appearance.colors.colSurfaceContainer : Appearance.colors.colTooltip
        radius: root.rich ? Appearance.rounding.small : Appearance.rounding.extraSmall

        Loader {
            id: customContent

            // No width is set here: content that fills it would feed its new implicit width back
            // into this binding.
            active: root.custom
            sourceComponent: root.contentComponent
            x: card.horizontalPadding
            y: card.topPadding
        }

        ColumnLayout {
            id: content

            visible: !root.custom
            // Not anchored, so the wrapped text drives the card's height.
            x: card.horizontalPadding
            y: card.topPadding
            width: Math.min(implicitWidth, card.maxWidth - card.horizontalPadding * 2)
            spacing: 0

            Text {
                // M3 titleSmall.
                visible: root.rich && root.subhead !== ""
                textFormat: Text.PlainText
                text: root.subhead
                color: Appearance.colors.colOnSurfaceVariant
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.font.pixelSize.smallPlus
                font.weight: Font.Medium
                lineHeight: 20
                lineHeightMode: Text.FixedHeight
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.preferredHeight: lineCount * lineHeight
            }

            Text {
                // M3 bodyMedium when rich, bodySmall when plain.
                textFormat: Text.PlainText
                text: root.text
                color: root.rich ? Appearance.colors.colOnSurfaceVariant : Appearance.colors.colOnTooltip
                font.family: Appearance.font.family.main
                font.pixelSize: root.rich ? Appearance.font.pixelSize.smallPlus : Appearance.font.pixelSize.smaller
                lineHeight: root.rich ? 20 : 16
                lineHeightMode: Text.FixedHeight
                wrapMode: Text.Wrap
                horizontalAlignment: root.rich ? Text.AlignLeft : Text.AlignHCenter
                Layout.fillWidth: true
                // Qt's implicit height for a 12px line is a pixel taller than Material 3's 16px line
                // box, which would push the plain tooltip past its 24px minimum height.
                Layout.preferredHeight: lineCount * lineHeight
            }
        }
    }
}
