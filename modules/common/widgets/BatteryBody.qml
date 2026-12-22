import QtQuick
import qs.modules.common
import qs.modules.common.functions
import "../../../services/battery_glyph.js" as BatteryGlyph

/**
 * The battery drawing: a filled body with the percentage cut out of it and one trailing glyph.
 *
 * It takes its state as properties so the choice of glyph stays testable in
 * `services/battery_glyph.js`. It has no MouseArea because the lock screen also uses it, and
 * there a press anywhere must raise the password prompt.
 */
Item {
    id: root

    required property real percentage
    required property bool isCharging
    required property bool isPluggedIn
    required property bool isCritical

    /// The colour of the glyph and of an idle battery. The bar and lock screen backdrops differ.
    required property color foreground

    property real glyphSize: 14

    readonly property real glyphOverlap: -5

    readonly property string glyph: BatteryGlyph.pickGlyph(root)

    // Exposed for the battery-body test fixture.
    readonly property alias fillColor: batteryProgress.highlightColor

    // Reserves the trailing slot in every state. Otherwise plugging in would shift the bar items
    // beside this, because ClippedProgressBar's width counts the nob but not the glyph.
    implicitWidth: batteryProgress.valueBarWidth + 5
    implicitHeight: batteryProgress.implicitHeight

    ClippedProgressBar {
        id: batteryProgress

        anchors.verticalCenter: parent.verticalCenter
        value: root.percentage
        text: Math.round(root.percentage * 100)
        highlightColor: {
            if (BatteryGlyph.usesChargingFill(root))
                return Appearance.colors.colBatteryCharging;
            if (root.isCritical)
                return Appearance.colors.colBatteryCritical;
            return root.foreground;
        }
        trackColor: ColorUtils.transparentize(root.foreground, 0.5)
        showNob: root.glyph === BatteryGlyph.Glyph.Nob
        nobFilled: BatteryGlyph.nobFilled(root)
    }

    MaterialSymbol {
        anchors.left: batteryProgress.right
        anchors.leftMargin: root.glyphOverlap
        anchors.verticalCenter: batteryProgress.verticalCenter

        visible: root.glyph === BatteryGlyph.Glyph.Bolt
        text: "bolt"
        iconSize: root.glyphSize
        fill: 1
        color: root.foreground
    }
}
