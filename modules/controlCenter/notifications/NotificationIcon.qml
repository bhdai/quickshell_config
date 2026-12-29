import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets
import qs.services

/// The sender's icon in a cookie. Each app always gets the same number of lobes.
Item {
    id: root

    property var notif
    property real size: 40
    // Relaxes the cookie into a circle, for a pressed or opened card.
    property bool morphed: false
    property bool showDot: false

    readonly property bool critical: root.notif?.critical ?? false
    readonly property int appHash: (root.notif?.appName ?? "").split("").reduce((sum, char) => sum + char.charCodeAt(0), 0)

    implicitWidth: size
    implicitHeight: size

    CookieShape {
        anchors.fill: parent
        lobes: root.critical ? 12 : [4, 6, 7, 8, 9][root.appHash % 5]
        amplitude: root.morphed ? 0 : root.critical ? 0.07 : 0.05
        color: root.critical ? Appearance.colors.colError : Appearance.colors.colSecondaryContainer
        rotation: root.morphed ? 60 : 0

        Behavior on amplitude {
            NumberAnimation { duration: 350; easing.type: Easing.OutBack }
        }
        Behavior on rotation {
            SpringAnimation { spring: 3; damping: 0.25 }
        }
    }

    IconImage {
        id: appIcon
        anchors.centerIn: parent
        implicitSize: Math.round(root.size * 0.58)
        visible: status === Image.Ready
        source: {
            if (!root.notif)
                return "";
            const image = root.notif.image ?? "";
            const imageIcon = Notifications.pictureSource(image) ? "" : Notifications.unwrapImage(image);
            for (const icon of [root.notif.appIcon, imageIcon]) {
                if (!icon)
                    continue;
                if (icon.startsWith("/"))
                    return `file://${icon}`;
                const path = Quickshell.iconPath(icon, true);
                if (path)
                    return path;
            }
            const guessed = AppSearch.guessIcon(root.notif.desktopEntry || root.notif.appName);
            // Generic icons are rejected in favour of the symbol below.
            if (!guessed || guessed === "image-missing" || guessed === "application-x-executable")
                return "";
            return Quickshell.iconPath(guessed, true);
        }
    }

    MaterialSymbol {
        anchors.centerIn: parent
        visible: !appIcon.visible
        text: root.critical ? "priority_high" : "notifications"
        iconSize: root.size * 0.55
        fill: 1
        color: root.critical ? Appearance.colors.colOnError : Appearance.colors.colOnSecondaryContainer
    }

    Rectangle {
        x: root.width - width + 1
        y: -1
        width: 12
        height: 12
        radius: 6
        color: Appearance.colors.colPrimary
        border.width: 2
        border.color: Appearance.m3colors.m3surfaceContainer
        scale: root.showDot ? 1 : 0

        Behavior on scale {
            SpringAnimation { spring: 4; damping: 0.3 }
        }
    }
}
