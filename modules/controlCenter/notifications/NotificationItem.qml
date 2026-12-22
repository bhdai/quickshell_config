import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets
import qs.services

Item {
    id: root
    property var notif
    property bool collapsed: false
    property bool inGroup: false
    property int groupCount: 0
    property bool showExpandChevron: false
    property bool showHeader: true
    property bool compact: false
    signal closeClicked()
    signal expandClicked()

    // Helper: Determine if image value is a real image (not an icon name/file)
    function isRealImage(imageValue: string): bool {
        if (!imageValue) return false;
        // SVG files in icon directories are icons, not real images - should show in header
        if (imageValue.endsWith(".svg") && imageValue.includes("/icons/")) return false;
        if (imageValue.startsWith("image://qsimage/")) return true;
        if (imageValue.startsWith("file://")) return true;
        if (imageValue.startsWith("http://") || imageValue.startsWith("https://")) return true;
        if (imageValue.includes("/")) return true;
        return false;
    }

    width: parent?.width ?? 300
    implicitHeight: mainLayout.implicitHeight + (root.compact ? 4 : 10)

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: root.showHeader ? 8 : 0
        color: root.showHeader ? Appearance.colors.colLayer1 : "transparent"

        ColumnLayout {
            id: mainLayout
            anchors.fill: parent
            anchors.margins: root.compact ? 2 : 5
            spacing: 0

            // header Section
            RowLayout {
                visible: root.showHeader
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                Layout.bottomMargin: 4

                Item {
                    id: iconContainer
                    implicitWidth: 20
                    implicitHeight: 20

                    // Show app icon if available and loads successfully
                    IconImage {
                        id: appIconImage
                        anchors.fill: parent
                        source: {
                            if (!root.notif) return "";
                            // Priority 1: appIcon from notification
                            if (root.notif.appIcon) {
                                let resolved = Quickshell.iconPath(root.notif.appIcon, true);
                                if (resolved) return resolved;
                            }
                            // Priority 2: icon/svg in image field (not a real image like screenshot)
                            if (root.notif.image && !root.isRealImage(root.notif.image)) {
                                let imagePath = root.notif.image;
                                // Handle SVG icon file paths directly (only from icon directories)
                                if (imagePath.endsWith(".svg") && imagePath.includes("/icons/")) {
                                    if (imagePath.startsWith("/")) {
                                        return "file://" + imagePath;
                                    }
                                    return imagePath;
                                }
                                // Try icon name resolution
                                let resolved = Quickshell.iconPath(imagePath, true);
                                if (resolved) return resolved;
                            }
                            // Priority 3: use AppSearch.guessIcon for robust resolution
                            if (root.notif.appName) {
                                let guessed = AppSearch.guessIcon(root.notif.appName);
                                // Reject generic fallback icons - we prefer our own fallback
                                if (guessed && guessed !== "image-missing" && guessed !== "application-x-executable") {
                                    return Quickshell.iconPath(guessed, true);
                                }
                            }
                            return "";
                        }
                        implicitSize: 20
                        visible: status === Image.Ready
                    }

                    // Show fallback icon if app icon not provided or failed to load
                    CustomIcon {
                        id: fallbackIcon
                        anchors.fill: parent
                        source: "software-update-urgent-symbolic.svg"
                        width: 20
                        height: 20
                        visible: appIconImage.status !== Image.Ready
                    }
                }

                Text {
                    text: root.notif ? root.notif.appName : ""
                    textFormat: Text.PlainText
                    Layout.leftMargin: 8
                    opacity: 0.8
                    color: Appearance.colors.colOnLayer0
                    font.pointSize: 10
                }

                // Group count badge (shown when part of a group with count > 1)
                Rectangle {
                    visible: root.groupCount > 1
                    Layout.leftMargin: 4
                    width: Math.max(groupCountText.implicitWidth + 8, 20)
                    height: 18
                    radius: 9
                    color: Appearance.m3colors.m3primary

                    Text {
                        id: groupCountText
                        anchors.centerIn: parent
                        text: root.groupCount
                        color: Appearance.m3colors.m3onPrimary
                        font.pixelSize: 10
                        font.bold: true
                    }
                }

                Item {
                    Layout.fillWidth: true
                } // spacer

                Text {
                    id: timeDisplay
                    opacity: 0.7
                    color: Appearance.colors.colOnLayer0
                    font.pointSize: 9
                    text: {
                        if (root.notif && root.notif.time) {
                            var notifTime = new Date(root.notif.time);
                            var now = new Date();
                            var diffMs = now - notifTime;
                            var diffSecs = Math.floor(diffMs / 1000);
                            var diffMins = Math.floor(diffSecs / 60);
                            var diffHours = Math.floor(diffMins / 60);
                            var diffDays = Math.floor(diffHours / 24);

                            if (diffSecs < 60) {
                                return "just now";
                            } else if (diffMins < 60) {
                                return diffMins + "m ago";
                            } else if (diffHours < 24) {
                                return diffHours + "h ago";
                            } else if (diffDays === 1) {
                                return "yesterday";
                            } else if (diffDays < 7) {
                                return diffDays + "d ago";
                            } else {
                                // for older notifications, show the date
                                return Qt.formatDateTime(notifTime, "MMM d");
                            }
                        }
                        return "";
                    }
                }

                // Expand/collapse chevron for groups
                MouseArea {
                    id: expandChevronButton
                    visible: root.showExpandChevron
                    Layout.preferredWidth: 20
                    Layout.preferredHeight: 20
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expandClicked()

                    CustomIcon {
                        source: "go-down-symbolic"
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        colorize: true
                        color: Appearance.colors.colOnLayer0
                        rotation: 0
                        Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
                    }
                }

                MouseArea {
                    id: closeButtonContainer
                    property real iconSize: 15
                    implicitWidth: iconSize
                    implicitHeight: iconSize
                    hoverEnabled: true
                    onClicked: {
                        if (root.inGroup) {
                            root.closeClicked();
                        } else {
                            Notifications.discardNotification(root.notif.notificationId);
                        }
                    }
                    CustomIcon {
                        id: closeIcon
                        source: "window-close-symbolic"
                        anchors.centerIn: parent
                        width: closeButtonContainer.iconSize
                        height: closeButtonContainer.iconSize
                        colorize: true
                        color: closeButtonContainer.pressed ? "red" : Appearance.colors.colPowerButton
                    }
                }
            }

            // separator
            Rectangle {
                visible: root.showHeader
                Layout.fillWidth: true
                height: 1
                color: Appearance.colors.colOnLayer0
                opacity: 0.2
            }

            // content section
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: root.compact ? 0 : 8
                Layout.bottomMargin: root.compact ? 0 : 8
                Layout.leftMargin: root.compact ? 3 : 5
                Layout.rightMargin: root.compact ? 3 : 5
                spacing: 10

                ClippingWrapperRectangle {
                    radius: 8
                    antialiasing: true
                    visible: !root.compact && root.isRealImage(root.notif?.image ?? "") && notificationImage.status === Image.Ready
                    Item {
                        id: notificationImageContainer
                        implicitWidth: 86
                        implicitHeight: 86
                        anchors.centerIn: parent

                        Image {
                            id: notificationImage
                            anchors.fill: parent
                            source: {
                                if (!root.compact && root.notif && root.notif.image) {
                                    let imagePath = root.notif.image;

                                    // Handle image://qsimage/ URLs (actual notification images from D-Bus)
                                    if (imagePath.startsWith("image://qsimage/")) {
                                        return imagePath;
                                    }

                                    // Handle image://icon/ prefix (some apps use this format)
                                    if (imagePath.startsWith("image://icon/")) {
                                        const stripped = imagePath.replace("image://icon/", "");
                                        // Check if stripped value is an icon name (no path separator)
                                        if (!stripped.includes("/")) {
                                            return Quickshell.iconPath(stripped, "");
                                        }
                                        // It's a file path, convert to file:// URL
                                        if (stripped.startsWith("~/"))
                                            return "file://" + stripped.replace("~", Quickshell.homePath);
                                        return "file://" + stripped;
                                    }

                                    // Detect if image is actually an icon name (no path separators or schemes)
                                    // Some apps (SafeEyes, fish) put icon names in the image field
                                    if (!imagePath.includes("/") && !imagePath.includes("://")) {
                                        // It's likely an icon name, resolve it via Quickshell.iconPath()
                                        return Quickshell.iconPath(imagePath, "");
                                    }

                                    // handle normal "~/" paths
                                    if (imagePath.startsWith("~/"))
                                        return "file://" + imagePath.replace("~", Quickshell.homePath);

                                    // handle already-valid file URLs
                                    if (imagePath.startsWith("file://"))
                                        return imagePath;

                                    // default case (could be a direct path)
                                    return imagePath;
                                }
                                return "";
                            }
                            sourceSize.width: width * 2
                            sourceSize.height: height * 2
                            fillMode: Image.PreserveAspectCrop
                            cache: false
                            antialiasing: true
                            asynchronous: true
                            visible: source !== ""

                            // Component.onCompleted: {
                            //     console.log("Notification image source:", notificationImage.source);
                            // }
                        }
                    }
                }

                // right column: summary & body
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.compact ? 0 : 3

                    // Compact mode: summary + body preview on one line
                    RowLayout {
                        visible: root.compact
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            text: root.notif ? (root.notif.summary || "") : ""
                            textFormat: Text.PlainText
                            font.bold: true
                            font.pixelSize: 12
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            color: Appearance.colors.colOnLayer0
                            Layout.maximumWidth: Math.min(implicitWidth, root.width * 0.4)
                        }

                        Text {
                            text: root.notif ? Notifications.previewBody(root.notif.body) : ""
                            textFormat: Text.PlainText
                            visible: text !== ""
                            font.pixelSize: 12
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            color: Appearance.colors.colSubtext
                            Layout.fillWidth: true
                        }
                    }

                    // Normal mode: summary
                    Text {
                        visible: !root.compact
                        text: root.notif ? root.notif.summary : ""
                        textFormat: Text.PlainText
                        font.bold: true
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                        color: Appearance.colors.colOnLayer0
                        Layout.fillWidth: true
                    }

                    // Normal mode: body
                    Text {
                        visible: !root.compact
                        text: root.notif ? Notifications.styledBody(root.notif.body) : ""
                        wrapMode: Text.WordWrap
                        textFormat: Text.StyledText
                        color: Appearance.colors.colOnLayer0
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }
}
