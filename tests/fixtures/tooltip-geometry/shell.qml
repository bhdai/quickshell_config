import Quickshell
import QtQuick
import qs.modules.common.widgets

/**
 * Builds the tooltip offscreen and measures it: the Material 3 sizes with real font rendering,
 * and where an in-scene tooltip lands, including the flip at a window edge. It asserts geometry
 * only. It uses a FloatingWindow because a layer surface cannot be built without a Wayland
 * session, and there the compositor does the placing.
 */
ShellRoot {
    FloatingWindow {
        id: window

        implicitWidth: 800
        implicitHeight: 400
        visible: true

        TooltipContainer {
            id: plain
            text: "Volume"
        }

        TooltipContainer {
            id: wrapped
            text: "A tray description long enough that it has to wrap inside the plain chip instead of running off the side of the screen"
        }

        TooltipContainer {
            id: rich
            variant: TooltipContainer.Variant.Rich
            subhead: "A track title long enough to need the whole width of a rich tooltip and then some more"
            text: "An artist name"
        }

        TooltipContainer {
            id: richBody
            variant: TooltipContainer.Variant.Rich
            text: "Body with no subhead"
        }

        // Rows of a fixed size, so a padding regression shows as an exact number.
        TooltipContainer {
            id: custom
            variant: TooltipContainer.Variant.Rich
            contentComponent: Component {
                Column {
                    spacing: 10
                    Repeater {
                        model: 3
                        Rectangle {
                            width: 120
                            height: 18
                            color: "transparent"
                        }
                    }
                }
            }
        }

        Item {
            id: middle
            x: 360
            y: 200
            width: 80
            height: 40

            Tooltip {
                id: middleTip
                target: middle
                text: "Centred"
                surface: Tooltip.Surface.InScene
            }
        }

        Item {
            id: topEdge
            x: 8
            y: 0
            width: 40
            height: 30

            Tooltip {
                id: topTip
                target: topEdge
                text: "Flipped"
                surface: Tooltip.Surface.InScene
            }
        }

        function loadedContainer(target: Item): Item {
            for (const child of target.children) {
                if (child.item !== undefined && child.item !== null)
                    return child;
            }
            return null;
        }

        function report(label: string, container: Item): string {
            return `${label} ${Math.round(container.implicitWidth)}x${Math.round(container.implicitHeight)} shadow=${container.shadowMargin}`;
        }

        function measureScene(label: string, target: Item): bool {
            const loader = window.loadedContainer(target);
            if (loader === null) {
                console.log(`SCENE ${label} missing`);
                return false;
            }
            console.log(`SCENE ${label}=${Math.round(loader.x)},${Math.round(loader.y)} ${Math.round(loader.width)}x${Math.round(loader.height)}`);
            return true;
        }

        Timer {
            running: true
            interval: 150
            onTriggered: {
                console.log(window.report("PLAIN", plain));
                console.log(window.report("WRAPPED", wrapped));
                console.log(window.report("RICH", rich));
                console.log(window.report("RICHBODY", richBody));
                console.log(window.report("CUSTOM", custom));
                middleTip.hovered = true;
                centred.start();
            }
        }

        // One tooltip at a time, because TooltipManager dismisses the first when a second
        // anchor is hovered.
        Timer {
            id: centred
            interval: 150
            onTriggered: {
                window.measureScene("centred", middle);
                middleTip.hovered = false;
                topTip.hovered = true;
                flipped.start();
            }
        }

        Timer {
            id: flipped
            interval: 150
            onTriggered: {
                window.measureScene("flipped", topEdge);
                Qt.quit();
            }
        }
    }
}
