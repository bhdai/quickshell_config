import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "SysTrayLayout.js" as SysTrayLayout

/**
 * The overflow popup's surface: the hidden apps and a button that switches to editing, where the
 * pinned apps are shown as well and a click moves an app in or out of the bar.
 */
Rectangle {
    id: root

    // With nothing hidden, the only reason to open the popup is to bring something back.
    property bool editing: TrayService.unpinnedItems.length === 0

    readonly property var pinnedApps: editing ? TrayService.pinnedItems : []
    readonly property var hiddenApps: TrayService.unpinnedItems
    readonly property var arrangement: SysTrayLayout.arrange(pinnedApps.length, hiddenApps.length, 6)

    signal closeRequested()
    signal menuOpened()
    signal menuClosed()

    // `editing` starts as a binding, which would leave edit mode as soon as one app is hidden.
    Component.onCompleted: root.editing = root.editing

    implicitWidth: layout.implicitWidth + 16
    implicitHeight: layout.implicitHeight + 16
    radius: 28
    color: Appearance.colors.colLayer0
    border.width: 1
    border.color: Appearance.m3colors.m3outlineVariant

    component SpatialAnimation: NumberAnimation {
        duration: 350
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.animation.expressiveFastSpatial
    }

    component EffectAnimation: ColorAnimation {
        duration: 200
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.animation.expressiveEffects
    }

    component App: SysTrayItem {
        id: app

        readonly property bool pinned: TrayService.isPinned(modelData.id)

        implicitWidth: 40
        implicitHeight: 40
        iconSize: 22
        editing: root.editing
        cursorShape: Qt.PointingHandCursor
        onActivated: root.closeRequested()
        onMenuOpened: root.menuOpened()
        onMenuClosed: root.menuClosed()

        Rectangle {
            anchors.fill: parent
            z: -1
            radius: app.containsMouse ? 12 : 20
            scale: app.pressed ? 0.88 : 1
            color: {
                if (app.pinned)
                    return app.containsMouse ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colSecondaryContainer;
                return app.containsMouse ? Appearance.colors.colSurfaceContainerHighestHover : Appearance.colors.colSurfaceContainerHighest;
            }

            Behavior on radius {
                SpatialAnimation {}
            }
            Behavior on scale {
                SpatialAnimation {}
            }
            Behavior on color {
                EffectAnimation {}
            }
        }
    }

    component EditButton: MouseArea {
        id: editButton

        implicitWidth: 40
        implicitHeight: 40
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: {
            if (root.editing && root.hiddenApps.length === 0)
                root.closeRequested();
            else
                root.editing = !root.editing;
        }

        Rectangle {
            anchors.fill: parent
            radius: root.editing || editButton.pressed ? 12 : 20
            color: {
                if (root.editing)
                    return Appearance.colors.colPrimary;
                return editButton.containsMouse ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colSecondaryContainer;
            }

            Behavior on radius {
                SpatialAnimation {}
            }
            Behavior on color {
                EffectAnimation {}
            }
        }

        MaterialSymbol {
            anchors.centerIn: parent
            text: root.editing ? "check" : "edit"
            fill: 1
            iconSize: 22
            color: root.editing ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer
        }

        Tooltip {
            target: editButton
            side: Tooltip.Side.Below
            text: root.editing ? "Done" : "Choose what stays in the bar"
        }
    }

    component Apps: GridLayout {
        id: apps

        required property var items
        property bool endsWithEditButton: false

        visible: items.length > 0 || endsWithEditButton
        columns: root.arrangement.columns
        columnSpacing: 4
        rowSpacing: 4

        Repeater {
            model: ScriptModel {
                values: apps.items
            }
            delegate: App {}
        }

        // Holds the edit button in the corner: a column with nothing in it would collapse.
        Item {
            readonly property int firstColumn: apps.items.length % apps.columns
            readonly property int span: apps.columns - 1 - firstColumn

            visible: apps.endsWithEditButton && span > 0
            Layout.row: Math.floor(apps.items.length / apps.columns)
            Layout.column: firstColumn
            Layout.columnSpan: Math.max(1, span)
            Layout.fillWidth: true
        }

        EditButton {
            visible: apps.endsWithEditButton
            Layout.row: Math.floor(apps.items.length / apps.columns)
            Layout.column: apps.columns - 1
        }
    }

    RowLayout {
        id: layout
        anchors.centerIn: parent
        spacing: 8

        GridLayout {
            visible: root.pinnedApps.length > 0 || root.hiddenApps.length > 0
            columns: root.arrangement.wrapped ? 1 : 3
            columnSpacing: 8
            rowSpacing: 8

            Apps {
                items: root.pinnedApps
            }

            Rectangle {
                visible: root.pinnedApps.length > 0 && (root.arrangement.wrapped || root.hiddenApps.length > 0)
                Layout.alignment: Qt.AlignCenter
                Layout.fillWidth: root.arrangement.wrapped
                Layout.leftMargin: root.arrangement.wrapped ? 8 : 0
                Layout.rightMargin: root.arrangement.wrapped ? 8 : 0
                implicitWidth: 1
                implicitHeight: root.arrangement.wrapped ? 1 : 24
                color: Appearance.colors.colOutlineVariant
            }

            Apps {
                items: root.hiddenApps
                Layout.fillWidth: root.arrangement.wrapped
                endsWithEditButton: root.arrangement.wrapped
            }
        }

        Rectangle {
            visible: !root.arrangement.wrapped
            implicitWidth: 1
            implicitHeight: 24
            color: Appearance.colors.colOutlineVariant
        }

        EditButton {
            visible: !root.arrangement.wrapped
        }
    }
}
