import QtQuick
import Quickshell
import qs.modules.common
import "TooltipPlacement.js" as TooltipPlacement

/**
 * A Material 3 tooltip shown while `target` is hovered. Only one is on screen at a time.
 *
 *     MouseArea {
 *         Tooltip { target: parent; text: "Volume" }
 *     }
 *
 * This item is invisible and zero-sized, so it does not affect the layout it is declared in.
 *
 * Hover is deliberately the only trigger. For the same look without hover, use
 * `TooltipContainer` directly.
 */
Item {
    id: root

    enum Surface {
        Popup,
        InScene
    }

    enum Side {
        Above,
        Below
    }

    required property Item target
    property string text: ""
    /// Rich only. Setting it does not switch the variant.
    property string subhead: ""
    property int variant: TooltipContainer.Variant.Plain
    /// Rich only. See TooltipContainer.contentComponent: it must not be interactive.
    property Component contentComponent: null

    /**
     * `Popup` gives the tooltip its own Wayland surface so it can extend past the window that
     * raised it, which bar items need. `InScene` draws it as a child of `target`, clipped to
     * that window.
     */
    property int surface: Tooltip.Surface.Popup

    /// Material 3 puts tooltips above their anchor except in an app bar, so bar items pass `Below`.
    property int side: Tooltip.Side.Above

    /// Not named `enabled`, which Item already defines and propagates to children.
    property bool active: true

    readonly property bool showing: root.hovered && root.active && (root.text !== "" || root.subhead !== "" || root.contentComponent !== null)
    readonly property real gap: 4

    property bool hovered: false
    property bool animateEntry: true

    /// Called by TooltipManager when another tooltip takes over.
    function dismiss() {
        root.hovered = false;
    }

    visible: false

    onShowingChanged: {
        if (root.showing)
            root.animateEntry = TooltipManager.claim(root);
        else
            TooltipManager.release(root);
    }

    HoverHandler {
        parent: root.target
        enabled: root.target !== null
        onHoveredChanged: root.hovered = hovered
    }

    Loader {
        id: popupLoader

        active: root.showing && root.surface === Tooltip.Surface.Popup && root.target?.QsWindow?.window !== null

        sourceComponent: PopupWindow {
            id: popup

            visible: true
            color: "transparent"

            // Leaves room for the shadow, which would otherwise be clipped at the surface edge.
            implicitWidth: popupContainer.implicitWidth + popupContainer.shadowMargin * 2
            implicitHeight: popupContainer.implicitHeight + popupContainer.shadowMargin * 2

            // The compositor positions this surface and keeps it on screen, so TooltipPlacement.js
            // is only used for the in-scene case.
            anchor {
                window: root.target.QsWindow.window
                item: root.target
                edges: root.side === Tooltip.Side.Below ? Edges.Bottom : Edges.Top
                gravity: root.side === Tooltip.Side.Below ? Edges.Bottom : Edges.Top
                // The gap is measured to the visible card, but the margin applies to the surface,
                // which extends `shadowMargin` further out.
                margins.top: root.side === Tooltip.Side.Below ? root.gap - popupContainer.shadowMargin : 0
                margins.bottom: root.side === Tooltip.Side.Above ? root.gap - popupContainer.shadowMargin : 0
            }

            TooltipContainer {
                id: popupContainer
                anchors.centerIn: parent
                variant: root.variant
                text: root.text
                subhead: root.subhead
                contentComponent: root.contentComponent
            }

            TooltipMotion {
                target: popupContainer
                animate: root.animateEntry
            }
        }
    }

    Loader {
        id: sceneLoader

        // Parented to the target because children of this invisible item do not render.
        parent: root.target
        active: root.showing && root.surface === Tooltip.Surface.InScene
        z: 100

        x: placement.x
        y: placement.y

        readonly property point placement: root.placeInScene(sceneLoader.width, sceneLoader.height)

        sourceComponent: TooltipContainer {
            id: sceneContainer
            variant: root.variant
            text: root.text
            subhead: root.subhead
            contentComponent: root.contentComponent

            TooltipMotion {
                target: sceneContainer
                animate: root.animateEntry
            }
        }
    }

    // Returns a position in `target`'s coordinates. The bounds are the host window rather than the
    // screen, because the window clips an in-scene tooltip.
    function placeInScene(width, height) {
        const window = root.target?.Window.window;
        if (!window || width <= 0 || height <= 0)
            return Qt.point(0, 0);

        // Reading these makes the binding re-evaluate when the target moves or resizes; mapToItem
        // registers no dependency of its own.
        const geometry = [root.target.x, root.target.y, root.target.width, root.target.height];
        const origin = root.target.mapToItem(null, 0, 0);

        const placed = TooltipPlacement.place({
            x: origin.x,
            y: origin.y,
            width: geometry[2],
            height: geometry[3]
        }, {
            width: width,
            height: height
        }, {
            x: 0,
            y: 0,
            width: window.width,
            height: window.height
        }, root.side === Tooltip.Side.Below ? "below" : "above", root.gap);

        return root.target.mapFromItem(null, placed.x, placed.y);
    }
}
