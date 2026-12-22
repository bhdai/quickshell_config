import QtQuick
import QtQuick.Effects
import qs.modules.common
import qs.modules.common.functions

/**
 * The desktop's wallpaper, blurred and darkened.
 *
 * Nothing here can make the lock transparent: the surface below paints an opaque colour, so a
 * missing file, a decode failure or an unfinished load all fall back to that colour.
 */
Item {
    id: root

    property url source

    Image {
        id: wallpaper

        anchors.fill: parent
        source: root.source
        fillMode: Image.PreserveAspectCrop
        cache: false

        // Loading a large photo must not delay the lock.
        asynchronous: true
        sourceSize.width: root.width
        sourceSize.height: root.height

        // 64 is MultiEffect's ceiling for blurMax. blurMultiplier reaches past it by widening the
        // sample offsets, so raising it much further turns the blur blocky.
        layer.enabled: true
        layer.effect: MultiEffect {
            source: wallpaper
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            blurMultiplier: 0.5
            saturation: -0.28
        }
    }

    // Untinted, because the palette is generated from this image and a tint would push the photo toward
    // its own colours.
    Rectangle {
        anchors.fill: parent
        color: ColorUtils.transparentize(Appearance.m3colors.m3scrim, 0.7)
    }
}
