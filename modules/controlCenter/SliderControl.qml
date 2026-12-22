import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.modules.common

Item {
    id: root
    Layout.fillWidth: true
    implicitHeight: slider.implicitHeight

    property alias icon: slider.insetIconSource
    property alias value: slider.value
    property alias from: slider.from
    property alias to: slider.to

    signal moved(real value)

    StyledSlider {
        id: slider
        anchors.fill: parent
        configuration: StyledSlider.Configuration.M

        highlightColor: Appearance.colors.colPrimary
        trackColor: Appearance.colors.colLayer3
        handleColor: Appearance.colors.colPrimary
        dotColor: Appearance.colors.colLayer3
        dotColorHighlighted: Appearance.colors.colLayer3
        handleMargins: 6

        insetIconColorActive: Appearance.m3colors.m3onPrimaryFixed
        insetIconColorInactive: Appearance.colors.colOnLayer0
        enableInsetIcon: true

        onValueChanged: {
            if (pressed) {
                root.moved(value);
            }
        }
    }
}
