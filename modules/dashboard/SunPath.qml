import QtQuick
import qs.modules.common
import qs.modules.common.functions
import "weather_tile_geometry.js" as TileGeometry

/**
 * The sun tile's landscape: sky, ridge, ground and the sun on the ridge. It covers the whole
 * tile and is clipped to it, so `cornerRadius` must be the tile's own radius. The colours are
 * properties so that a palette change triggers a repaint.
 */
Canvas {
    id: root

    // From TileGeometry.sunTrack(): 0 at sunrise, 1 at sunset, and outside that range at night.
    property real progress: 0
    property real cornerRadius: 0

    readonly property color skyColor: Appearance.colors.colLayer1
    readonly property color ridgeColor: Appearance.colors.colSecondaryContainer
    // Translucent so that the ridge stays visible as it descends behind the ground.
    readonly property color groundColor: ColorUtils.transparentize(Appearance.colors.colLayer2, 0.25)
    readonly property color horizonColor: Appearance.colors.colOutlineVariant
    readonly property color sunColor: Appearance.colors.colSun

    onProgressChanged: requestPaint()
    onCornerRadiusChanged: requestPaint()
    onSkyColorChanged: requestPaint()
    onGroundColorChanged: requestPaint()
    onRidgeColorChanged: requestPaint()
    onHorizonColorChanged: requestPaint()
    onSunColorChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        // reset() also clears the clip region, which would otherwise intersect with itself
        // across repaints.
        ctx.reset();
        ctx.clearRect(0, 0, width, height);

        ctx.beginPath();
        ctx.roundedRect(0, 0, width, height, root.cornerRadius, root.cornerRadius);
        ctx.clip();

        // The ridge is painted whole and the ground laid over it, because painting the two
        // halves separately would leave a seam on the horizon.
        const ridge = TileGeometry.sunPath(width, height, TileGeometry.SUN_SAMPLES);
        ctx.beginPath();
        ctx.moveTo(ridge[0].x, ridge[0].y);
        for (let i = 1; i < ridge.length; i++)
            ctx.lineTo(ridge[i].x, ridge[i].y);
        ctx.lineTo(width, height);
        ctx.lineTo(0, height);
        ctx.closePath();

        ctx.fillStyle = root.ridgeColor;
        ctx.fill();

        const horizon = TileGeometry.sunHorizon(height);
        ctx.fillStyle = root.groundColor;
        ctx.fillRect(0, horizon, width, height - horizon);

        ctx.fillStyle = root.horizonColor;
        ctx.fillRect(0, horizon, width, 1);

        if (!TileGeometry.isDaylight(root.progress))
            return;

        const sun = TileGeometry.sunMarker(width, height, root.progress);
        const disc = TileGeometry.scallopedCircle(sun.x, sun.y, TileGeometry.SUN_MARKER_RADIUS, TileGeometry.SUN_MARKER_LOBES, TileGeometry.SUN_MARKER_SCALLOP, TileGeometry.SUN_MARKER_SAMPLES);
        ctx.beginPath();
        ctx.moveTo(disc[0].x, disc[0].y);
        for (let i = 1; i < disc.length; i++)
            ctx.lineTo(disc[i].x, disc[i].y);
        ctx.closePath();

        // Stroked before it is filled, so that only the outer half of the ring shows and
        // separates the sun from the ridge.
        ctx.lineWidth = TileGeometry.SUN_MARKER_RING * 2;
        ctx.strokeStyle = root.skyColor;
        ctx.stroke();
        ctx.fillStyle = root.sunColor;
        ctx.fill();
    }
}
