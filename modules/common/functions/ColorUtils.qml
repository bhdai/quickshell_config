pragma Singleton
import Quickshell

Singleton {
    id: root

    // Takes the HSV hue from color2 and everything else from color1.
    function colorWithHueOf(color1, color2) {
        var c1 = Qt.color(color1);
        var c2 = Qt.color(color2);

        var hue = c2.hsvHue;
        var sat = c1.hsvSaturation;
        var val = c1.hsvValue;
        var alpha = c1.a;

        return Qt.hsva(hue, sat, val, alpha);
    }

    // Takes the HSV saturation from color2 and everything else from color1.
    function colorWithSaturationOf(color1, color2) {
        var c1 = Qt.color(color1);
        var c2 = Qt.color(color2);

        var hue = c1.hsvHue;
        var sat = c2.hsvSaturation;
        var val = c1.hsvValue;
        var alpha = c1.a;

        return Qt.hsva(hue, sat, val, alpha);
    }

    // Sets the HSL lightness (0-1).
    function colorWithLightness(color, lightness) {
        var c = Qt.color(color);
        return Qt.hsla(c.hslHue, c.hslSaturation, lightness, c.a);
    }

    // Takes the HSL lightness from color2 and everything else from color1.
    function colorWithLightnessOf(color1, color2) {
        var c2 = Qt.color(color2);
        return colorWithLightness(color1, c2.hslLightness);
    }

    // Takes HSL hue and saturation from color2, lightness and alpha from color1.
    function adaptToAccent(color1, color2) {
        var c1 = Qt.color(color1);
        var c2 = Qt.color(color2);

        var hue = c2.hslHue;
        var sat = c2.hslSaturation;
        var light = c1.hslLightness;
        var alpha = c1.a;

        return Qt.hsla(hue, sat, light, alpha);
    }

    // `percentage` (0-1) is the share of color1: 1 is all color1, 0 is all color2.
    function mix(color1, color2, percentage = 0.5) {
        var c1 = Qt.color(color1);
        var c2 = Qt.color(color2);
        return Qt.rgba(percentage * c1.r + (1 - percentage) * c2.r, percentage * c1.g + (1 - percentage) * c2.g, percentage * c1.b + (1 - percentage) * c2.b, percentage * c1.a + (1 - percentage) * c2.a);
    }

    // Reduces the color's existing alpha by the fraction `percentage` (0-1). Use applyAlpha to
    // replace the alpha instead.
    function transparentize(color, percentage = 1) {
        var c = Qt.color(color);
        return Qt.rgba(c.r, c.g, c.b, c.a * (1 - percentage));
    }

    function applyAlpha(color, alpha) {
        var c = Qt.color(color);
        var a = Math.max(0, Math.min(1, alpha));
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    /**
     * Solves for the color that, painted at `alpha` over `backdrop`, composites to `desired`.
     * Material 3 surface tones assume opaque layers; painted translucent as they are, they would
     * drift toward the backdrop.
     *
     * The returned color already carries `alpha`, so do not apply it again. Channels are clamped
     * to the displayable range, so at low alpha the result may not reach `desired`.
     */
    function solveOverlayColor(backdrop, desired, alpha) {
        var a = Math.max(0, Math.min(1, alpha));
        if (a <= 0)
            return Qt.rgba(0, 0, 0, 0);

        var bg = Qt.color(backdrop);
        var fg = Qt.color(desired);
        var solve = (want, under) => Math.max(0, Math.min(1, (want - under * (1 - a)) / a));

        return Qt.rgba(solve(fg.r, bg.r), solve(fg.g, bg.g), solve(fg.b, bg.b), a);
    }
}
