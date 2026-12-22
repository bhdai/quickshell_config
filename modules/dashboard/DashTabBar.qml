import QtQuick
import qs.modules.common
import qs.modules.common.widgets
import "dashboard_metrics.js" as Metrics

/**
 * Material 3 primary tabs. The indicator is as wide as the active tab's content rather than its
 * cell.
 */
Item {
    id: root

    required property var tabs
    required property string current
    // The bar's width once the card has finished resizing to the selected destination. The
    // bar's own width is still animating during a switch, so the indicator cannot be placed
    // from it.
    required property real settledBarWidth
    property Item gridFocusTarget: null

    readonly property int currentIndex: root.tabs.findIndex(tab => tab.key === root.current)

    readonly property Item currentItem: indicator.activeTab
    readonly property bool activeTabFocused: currentItem?.activeFocus ?? false

    signal selected(string tab)

    // M3's minimum indicator length.
    readonly property real minimumIndicator: 24
    // The tabs stop above this lane, so a hover layer never draws over the indicator or
    // divider.
    readonly property real indicatorHeight: 3
    // Read by the geometry fixtures in tests/.
    readonly property Item indicatorItem: indicator

    function focusCurrentTab(): bool {
        if (!root.currentItem)
            return false;
        root.currentItem.forceActiveFocus();
        return true;
    }

    onCurrentChanged: Qt.callLater(root.focusCurrentTab)
    Component.onCompleted: Qt.callLater(root.focusCurrentTab)

    implicitHeight: Metrics.TABBAR_H

    Row {
        id: row
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.height - root.indicatorHeight

        Repeater {
            id: repeater
            model: root.tabs

            delegate: Item {
                id: tab
                required property int index
                required property var modelData
                readonly property bool active: root.current === modelData.key
                // The content's natural width, which does not depend on the cell, so the
                // indicator can read it while the card is still resizing.
                readonly property real contentWidth: Math.max(icon.implicitWidth, label.implicitWidth)

                width: row.width / repeater.count
                height: row.height

                Keys.priority: Keys.BeforeItem
                Keys.onPressed: event => {
                    if (!tab.active || root.current !== "wallpaper" || !root.gridFocusTarget)
                        return;
                    if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                        event.accepted = true;
                        root.gridFocusTarget.focusEntry();
                    }
                }

                // Fills the cell because the whole cell accepts the pointer.
                Rectangle {
                    anchors.fill: parent
                    radius: Appearance.rounding.small
                    color: hover.hovered ? Appearance.colors.colLayer1Hover : "transparent"

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.animation.elementMove.duration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animation.expressiveEffects
                        }
                    }
                }

                Column {
                    id: content
                    anchors.centerIn: parent

                    MaterialSymbol {
                        id: icon
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tab.modelData.icon
                        iconSize: 24
                        fill: tab.active ? 1 : 0
                        color: tab.active ? Appearance.colors.colPrimary : Appearance.colors.colOnSurfaceVariant

                        Behavior on fill {
                            NumberAnimation {
                                duration: Appearance.animation.elementMove.duration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animation.expressiveEffects
                            }
                        }
                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.animation.elementMove.duration
                                easing.type: Appearance.animation.elementMove.type
                            }
                        }
                    }

                    Text {
                        id: label
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tab.modelData.label
                        font.family: Appearance.font.family.main
                        font.pixelSize: Appearance.font.pixelSize.small
                        font.weight: Font.Medium
                        color: tab.active ? Appearance.colors.colPrimary : Appearance.colors.colOnSurfaceVariant

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.animation.elementMove.duration
                                easing.type: Appearance.animation.elementMove.type
                            }
                        }
                    }
                }

                HoverHandler {
                    id: hover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.selected(tab.modelData.key)
                }
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 1
        color: Appearance.colors.colOutlineVariant
    }

    Rectangle {
        id: indicator
        anchors.bottom: parent.bottom
        height: root.indicatorHeight
        radius: height / 2
        color: Appearance.colors.colPrimary

        // Null until the delegates exist.
        readonly property Item activeTab: {
            for (let i = 0; i < repeater.count; i++) {
                const item = repeater.itemAt(i);
                if (item && item.active)
                    return item;
            }
            return null;
        }

        // Computed from the settled width rather than read from the laid-out row. A Behavior
        // restarts its animation whenever its target changes, so a target that moved with the
        // resizing card would hold the indicator back until the card had arrived.
        readonly property real stride: root.settledBarWidth / repeater.count

        // The position uses targetWidth, not the animating width, for the same reason: reading
        // `width` would re-target the x animation on every frame.
        readonly property real targetWidth: activeTab ? Math.max(root.minimumIndicator, activeTab.contentWidth) : 0
        readonly property real targetX: stride * root.currentIndex + (stride - targetWidth) / 2

        // The card is rebuilt on every open. Without this the indicator would slide in from the
        // left edge each time.
        property bool placed: false
        Component.onCompleted: Qt.callLater(() => indicator.placed = true)

        width: targetWidth
        x: targetX

        Behavior on x {
            enabled: indicator.placed
            NumberAnimation {
                duration: Appearance.animation.elementMove.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
            }
        }
        // This curve overshoots, so the indicator appears to stretch between labels.
        Behavior on width {
            enabled: indicator.placed
            NumberAnimation {
                duration: Appearance.animation.elementMove.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.expressiveFastSpatial
            }
        }
    }
}
