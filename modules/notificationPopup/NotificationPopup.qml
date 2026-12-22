import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: root

    required property var notif

    width: 400
    implicitHeight: mainLayout.implicitHeight + 10
    radius: 15
    color: Appearance.colors.colLayer0
    border.width: 1
    border.color: Appearance.m3colors.m3outlineVariant

    // Whether the image field holds a picture rather than an icon name or icon file.
    function isRealImage(imageValue: string): bool {
        if (!imageValue) return false;
        if (imageValue.endsWith(".svg") && imageValue.includes("/icons/")) return false;
        if (imageValue.startsWith("image://qsimage/")) return true;
        if (imageValue.startsWith("file://")) return true;
        if (imageValue.startsWith("http://") || imageValue.startsWith("https://")) return true;
        if (imageValue.includes("/")) return true;
        return false;
    }

    HoverHandler {
        id: hoverHandler
        onHoveredChanged: {
            if (root.notif) {
                if (hovered) {
                    root.notif.timeLeft = root.notif.timeout
                    root.notif.setPaused(true);
                } else {
                    root.notif.setPaused(false);
                }
            }
        }
    }

    // A delegate destroyed under the pointer never reports the hover ending.
    Component.onDestruction: root.notif?.setPaused(false)

    MouseArea {
        anchors.fill: parent

        onClicked: {
            Notifications.hideNotificationPopup(root.notif.notificationId);
        }
    }

    ColumnLayout {
        id: mainLayout
        anchors.fill: parent
        anchors.margins: 5
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            Layout.bottomMargin: 4

            Item {
                id: iconContainer
                implicitWidth: 20
                implicitHeight: 20

                IconImage {
                    id: appIconImage
                    anchors.fill: parent
                    source: {
                        if (!root.notif) return "";
                        if (root.notif.appIcon) {
                            let resolved = Quickshell.iconPath(root.notif.appIcon, true);
                            if (resolved) return resolved;
                        }
                        if (root.notif.image && !root.isRealImage(root.notif.image)) {
                            let imagePath = root.notif.image;
                            if (imagePath.endsWith(".svg") && imagePath.includes("/")) {
                                if (imagePath.startsWith("/")) {
                                    return "file://" + imagePath;
                                }
                                return imagePath;
                            }
                            let resolved = Quickshell.iconPath(imagePath, true);
                            if (resolved) return resolved;
                        }
                        if (root.notif.appName) {
                            let guessed = AppSearch.guessIcon(root.notif.appName);
                            // Skip generic icons in favour of this popup's own fallback.
                            if (guessed && guessed !== "image-missing" && guessed !== "application-x-executable") {
                                return Quickshell.iconPath(guessed, true);
                            }
                        }
                        return "";
                    }
                    implicitSize: 20
                    visible: status === Image.Ready
                }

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

            Item {
                Layout.fillWidth: true
            }

            Text {
                id: timeDisplay
                opacity: 0.7
                color: Appearance.colors.colOnLayer0
                font.pointSize: 9
                Component.onCompleted: {
                    timeDisplay.text = Time.hoursMinutes;
                }
            }

            Item {
                id: closeButtonContainer
                property real iconSize: 15
                implicitWidth: iconSize
                implicitHeight: iconSize
                CustomIcon {
                    id: closeIcon
                    source: "window-close-symbolic"
                    anchors.centerIn: parent
                    width: closeButtonContainer.iconSize
                    height: closeButtonContainer.iconSize
                    colorize: true
                    color: Appearance.colors.colPowerButton
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Appearance.colors.colOnLayer0
            opacity: 0.2
        }

        Rectangle {
            id: progressBar
            width: parent.width * (root.notif.timeLeft > 0 && root.notif.timeout > 0 ? notif.timeLeft / notif.timeout : 0)
            Layout.bottomMargin: 5
            height: 3
            radius: 3
            color: Appearance.colors.colPrimary

            Behavior on width {
                NumberAnimation {
                    duration: 50
                    easing.type: Easing.Linear
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 8
            Layout.bottomMargin: 8
            Layout.leftMargin: 5
            Layout.rightMargin: 5
            spacing: 10

            ClippingWrapperRectangle {
                radius: 8
                antialiasing: true
                visible: root.isRealImage(root.notif?.image ?? "") && notificationImage.status === Image.Ready
                Item {
                    id: notificationImageContainer
                    implicitWidth: 86
                    implicitHeight: 86
                    anchors.centerIn: parent

                    Image {
                        id: notificationImage
                        anchors.fill: parent
                        source: {
                            if (root.notif && root.notif.image) {
                                let imagePath = root.notif.image;

                                if (imagePath.startsWith("image://qsimage/")) {
                                    return imagePath;
                                }

                                // Some apps wrap an icon name or a file path in this prefix.
                                if (imagePath.startsWith("image://icon/")) {
                                    const stripped = imagePath.replace("image://icon/", "");
                                    if (!stripped.includes("/")) {
                                        return Quickshell.iconPath(stripped, "");
                                    }
                                    if (stripped.startsWith("~/"))
                                        return "file://" + stripped.replace("~", Quickshell.homePath);
                                    return "file://" + stripped;
                                }

                                // Some apps (SafeEyes, fish) put icon names in the image field.
                                if (!imagePath.includes("/") && !imagePath.includes("://")) {
                                    return Quickshell.iconPath(imagePath, "");
                                }

                                if (imagePath.startsWith("~/"))
                                    return "file://" + imagePath.replace("~", Quickshell.homePath);

                                if (imagePath.startsWith("file://"))
                                    return imagePath;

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

                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Text {
                    text: root.notif ? root.notif.summary : ""
                    textFormat: Text.PlainText
                    font.bold: true
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                    color: Appearance.colors.colOnLayer0
                    Layout.fillWidth: true
                }

                Text {
                    text: root.notif ? Notifications.styledBody(root.notif.body) : ""
                    wrapMode: Text.WordWrap
                    textFormat: Text.StyledText
                    color: Appearance.colors.colOnLayer0
                    Layout.fillWidth: true
                    maximumLineCount: 20
                    elide: Text.ElideRight
                }
            }
        }

        RowLayout {
            id: actionsRow
            Layout.fillWidth: true
            Layout.topMargin: 6
            Layout.leftMargin: 5
            Layout.rightMargin: 5
            spacing: 6
            visible: root.notif && root.notif.actions && root.notif.actions.length > 0

            Repeater {
                model: root.notif ? root.notif.actions : []
                delegate: RippleButton {
                    buttonText: modelData.text
                    buttonRadius: 8
                    colBackground: Appearance.colors.colLayer1
                    colBackgroundHover: Appearance.colors.colLayer1Hover
                    colRipple: Appearance.colors.colPrimary
                    implicitHeight: 32
                    padding: 12

                    contentItem: Text {
                        text: modelData.text
                        textFormat: Text.PlainText
                        color: Appearance.colors.colOnLayer0
                        font.pixelSize: Appearance.font.pixelSize.small
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    onClicked: Notifications.attemptInvokeAction(root.notif.notificationId, modelData.identifier)
                }
            }
        }

        Loader {
            id: inlineReplyLoader
            Layout.fillWidth: true
            Layout.topMargin: 4
            active: false
            sourceComponent: RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 5
                Layout.rightMargin: 5
                spacing: 6
                TextField {
                    id: replyField
                    Layout.fillWidth: true
                    placeholderText: "Reply…"
                    selectByMouse: true
                }
                RippleButton {
                    buttonText: "Send"
                    buttonRadius: 8
                    colBackground: Appearance.colors.colPrimary
                    colBackgroundHover: Appearance.colors.colPrimaryHover
                    colRipple: Appearance.colors.colLayer0
                    implicitHeight: 32
                    padding: 12
                    enabled: replyField.text.length > 0

                    contentItem: Text {
                        text: "Send"
                        color: Appearance.colors.colOnPrimary
                        font.pixelSize: Appearance.font.pixelSize.small
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    onClicked: {
                        root.notif.notification.sendInlineReply(replyField.text);
                        if (!root.notif.notification.resident) {
                            Notifications.discardNotification(root.notif.notificationId);
                        }
                    }
                }
            }
        }
    }
}
