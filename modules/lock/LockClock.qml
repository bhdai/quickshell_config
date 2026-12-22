import QtQuick
import qs.modules.common
import qs.services

/**
 * The clock and date. The reveal shrinks it with `scale` rather than by restyling the type, which
 * would lay the text out again on every frame.
 */
Column {
    id: root

    // The width of the output rather than of the clock. The caller must set it, because a Column has no
    // width of its own to size the type from.
    property real availableWidth: 0

    // Fractions of the output's width, clamped below to the bounds in Appearance.
    readonly property real timeFraction: 0.145
    readonly property real dateFraction: 0.016

    readonly property real timeSize: Math.max(Appearance.sizes.lockClockMin, Math.min(root.availableWidth * root.timeFraction, Appearance.sizes.lockClockMax))
    readonly property real dateSize: Math.max(Appearance.sizes.lockClockDateMin, Math.min(root.availableWidth * root.dateFraction, Appearance.sizes.lockClockDateMax))

    spacing: Appearance.sizes.lockClockGap

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Time.hoursMinutes
        color: Appearance.colors.colOnLayer0
        font.family: Appearance.font.family.main
        font.pixelSize: root.timeSize
        font.weight: Font.Normal

        // The tracking is tuned for this weight: a lighter face needs a more negative value and a heavier
        // one less.
        font.letterSpacing: -0.07 * root.timeSize
        lineHeight: 0.86

        // Tabular figures, so that the centred clock does not shift as the digits change.
        font.features: ({
            "tnum": 1
        })

        // The default distance fields are cached at a small base size and look blurry scaled up this
        // far.
        renderType: Text.CurveRendering
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDateTime(Time.date, "dddd, d MMMM")
        color: Appearance.colors.colOnSurfaceVariant
        font.family: Appearance.font.family.main
        font.pixelSize: root.dateSize
    }
}
