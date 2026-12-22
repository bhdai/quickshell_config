import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Effects
import qs.modules.common
import "WorkspaceModel.js" as WorkspaceModel

Item {
    id: root

    // Hyprland's focused workspace is global and would light the same dot on every output, so
    // each bar asks about its own.
    required property ShellScreen screen

    // The special workspace visible on this monitor. Written only by the `activespecial` handler
    // and the startup seed below.
    property string specialName: ""

    readonly property int activeSize: 16
    readonly property int verticalPadding: 5
    readonly property int dotWidth: 18
    readonly property int slotSpacing: 3
    readonly property int stride: dotWidth + slotSpacing
    readonly property int padding: 10
    readonly property int pillWidth: Math.round(dotWidth * 1.2)
    readonly property int occupiedDotSize: Math.round(activeSize * 0.6)
    readonly property int emptyDotSize: Math.round(activeSize * 0.4)
    readonly property int overlayWidth: Math.round(activeSize * 1.25)
    // MultiEffect's blur radius is in source pixels. It is oversized so that the row becomes an
    // unreadable smear rather than looking slightly out of focus.
    readonly property int specialBlurMax: Math.round(dotWidth * 1.23)

    // Drives the row's blur and scale and the overlay's opacity together. Hovering suppresses it,
    // so the row can be read while a special is raised.
    property real specialReveal: (workspaceRow.special.visible && !peekHover.hovered) ? 1 : 0

    Behavior on specialReveal {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }

    // The live Hyprland objects have to be read inside this binding. If they are first collected
    // into a JS variable, QML stops tracking them and the row freezes.
    readonly property var workspaceRow: WorkspaceModel.workspaceModel({
        workspaces: Hyprland.workspaces.values.map(workspace => ({
                    id: workspace.id,
                    name: workspace.name,
                    windowCount: workspace.toplevels?.values?.length ?? 0,
                    urgent: workspace.urgent
                })),
        activeId: Hyprland.monitorFor(root.screen)?.activeWorkspace?.id ?? 0,
        specialName: root.specialName
    })

    readonly property var rowGeometry: WorkspaceModel.pillGeometry({
        count: workspaceRow.slots.length,
        activeIndex: workspaceRow.activeIndex
    }, {
        dotWidth: dotWidth,
        spacing: slotSpacing,
        padding: padding,
        pillWidth: pillWidth
    })

    implicitWidth: rowGeometry.contentWidth
    implicitHeight: activeSize + 2 * verticalPadding

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Appearance.animation.elementMove.duration
            // Qt ignores `bezierCurve` unless the easing type is BezierSpline, which this token is.
            easing.type: Appearance.animation.elementMoveSlow.type
            easing.bezierCurve: Appearance.animation.expressiveFastSpatial
        }
    }

    // Visibility has to come from this event. `Hyprland.workspaces` lists a special whenever it
    // holds windows, shown or not, reports active: false while it is visible, and keeps it for
    // about 250 ms after a hide.
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name !== "activespecial")
                return;

            const special = WorkspaceModel.parseActiveSpecial(event.data);
            if (special.monitor === root.screen.name)
                root.specialName = special.name;
        }
    }

    // A special already raised when the shell starts or hot-reloads emits no event.
    Component.onCompleted: Hyprland.refreshMonitors()

    Timer {
        // Quickshell 0.3.0 has no specialWorkspace property on `HyprlandMonitor`, so the name is
        // read from the raw IPC object, which stays stale for roughly 250 ms after the refresh
        // request. Qt.callLater is too short.
        interval: 300
        running: true
        onTriggered: {
            // Never clears a name: this read can be older than what the events have reported.
            const seeded = Hyprland.monitorFor(root.screen)?.lastIpcObject?.specialWorkspace?.name ?? "";
            if (seeded !== "")
                root.specialName = seeded;
        }
    }

    // A MouseArea over the row would take hover and clicks away from the per-dot areas.
    HoverHandler {
        id: peekHover
    }

    Item {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        width: root.rowGeometry.contentWidth
        height: root.activeSize

        scale: 1 - 0.08 * root.specialReveal

        // Layering costs a texture and a render pass per frame while the row animates.
        layer.enabled: root.specialReveal > 0
        layer.effect: MultiEffect {
            source: row
            blurEnabled: true
            blur: root.specialReveal
            blurMax: root.specialBlurMax
        }

        Repeater {
            // A constant count, because a Repeater over an array rebuilds every delegate when the
            // array is reassigned. Each rebuilt slot would restart its fade, so the whole row would
            // blink whenever a workspace is created or destroyed.
            model: WorkspaceModel.MAX_SLOTS

            delegate: Item {
                id: slot

                required property int index

                // Null past the end of the row, since the delegates outlive a shrinking row.
                readonly property var entry: root.workspaceRow.slots[index] ?? null

                x: root.padding + index * root.stride
                width: root.dotWidth
                height: root.activeSize

                opacity: entry ? 1 : 0
                // An opacity-zero Item still takes clicks and hover, and these slots sit past the
                // widget's own width, which does not clip.
                visible: opacity > 0

                Behavior on opacity {
                    animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
                }

                // A separate state layer rather than a recolour of the dot, so that hover cannot be
                // mistaken for the active workspace.
                Rectangle {
                    anchors.centerIn: parent
                    width: root.activeSize
                    height: root.activeSize
                    radius: Appearance.rounding.full
                    color: Appearance.colors.colLayer0Hover
                    opacity: slotMouseArea.containsMouse ? 1 : 0

                    Behavior on opacity {
                        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    height: slot.entry?.occupied ? root.occupiedDotSize : root.emptyDotSize
                    width: height
                    radius: Appearance.rounding.full
                    color: {
                        if (slot.entry?.urgent)
                            return Appearance.m3colors.m3error;
                        return slot.entry?.occupied ? Appearance.colors.colOnLayer0 : Appearance.colors.colEmptyWorkspace;
                    }

                    Behavior on height {
                        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
                    }

                    Behavior on color {
                        animation: Appearance.animation.elementMove.colorAnimation.createObject(this)
                    }
                }

                MouseArea {
                    id: slotMouseArea

                    anchors.fill: parent
                    hoverEnabled: true
                    // Slot ids run 1..n, so the index gives the id. `entry` is already null for a slot
                    // clicked while it is fading out.
                    onClicked: Hyprland.dispatch(WorkspaceModel.focusCommand(slot.index + 1))
                }
            }
        }

        // Declared after the slots so that it covers the active dot.
        Rectangle {
            x: root.rowGeometry.pillX
            width: root.pillWidth
            height: root.activeSize
            radius: Appearance.rounding.full
            visible: root.workspaceRow.activeIndex >= 0
            color: {
                const index = root.workspaceRow.activeIndex;
                if (index >= 0 && root.workspaceRow.slots[index].urgent)
                    return Appearance.m3colors.m3error;
                return Appearance.colors.colPrimary;
            }

            Behavior on x {
                animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
            }

            Behavior on color {
                animation: Appearance.animation.elementMove.colorAnimation.createObject(this)
            }
        }
    }

    // Centred over the row without contributing to its size, so raising a special does not change
    // the widget's width.
    Rectangle {
        id: specialOverlay

        anchors.centerIn: row
        width: root.overlayWidth
        height: root.activeSize
        radius: Appearance.rounding.full
        color: Appearance.colors.colPrimary
        opacity: root.specialReveal
        visible: opacity > 0
    }
}
