import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.services

/**
 * Network, battery and keyboard layout, readable without unlocking.
 *
 * The network icon always shows, because a missing icon would look the same as no connection. The
 * network's name is left out because it would only tell a passer-by where the machine is connected.
 *
 * This uses BatteryBody rather than the bar's BatteryIndicator, whose MouseArea would swallow the
 * click that opens the password prompt.
 */
RowLayout {
    id: root

    readonly property real iconSize: Appearance.sizes.statusIcon
    readonly property color foreground: Appearance.colors.colOnLayer0

    spacing: Appearance.font.pixelSize.normal

    CustomIcon {
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: root.iconSize
        Layout.preferredHeight: root.iconSize

        source: Network.symbol
        colorize: true
        color: root.foreground
    }

    Loader {
        Layout.alignment: Qt.AlignVCenter

        active: Battery.available
        visible: active

        sourceComponent: BatteryBody {
            percentage: Battery.percentage
            isCharging: Battery.isCharging
            isPluggedIn: Battery.isPluggedIn
            isCritical: Battery.isCritical
            foreground: root.foreground
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignVCenter

        spacing: Appearance.font.pixelSize.smallest / 2
        // Empty until the query answers, and an icon with no code beside it would say nothing.
        visible: KeyboardLayout.layout !== ""

        CustomIcon {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: root.iconSize
            Layout.preferredHeight: root.iconSize

            source: "input-keyboard-symbolic"
            colorize: true
            color: root.foreground
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: KeyboardLayout.layout
            color: root.foreground
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.normal
        }
    }

    Connections {
        target: Lock

        function onSecureChanged(): void {
            if (Lock.secure)
                KeyboardLayout.refresh();
        }
    }

    // A surface built while `secure` is already up gets no change signal. That happens on a second
    // output and on every hot reload that keeps the lock.
    Component.onCompleted: if (Lock.secure)
        KeyboardLayout.refresh()
}
