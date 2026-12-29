import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import "./quickToggles/"
import "./notifications/"
import "./wifiNetwork/"
import "./bluetoothDevice/"
import "./audio/"

ColumnLayout {
    id: root
    spacing: 10

    implicitWidth: 420

    property real availableHeight: 780

    property int radius: 20
    property int margins: 15

    // Everything the card leaves. A panel that needs more scrolls, because the window is a fixed
    // layer surface.
    //
    // This reads the card's implicit height, not its laid-out one: the layout is sized from the
    // panel, so reading back a height it assigned would let one relayout feed the next.
    readonly property real maxPanelHeight: availableHeight - controlPannel.implicitHeight - spacing

    property alias topWindow: controlPannel
    property alias bottomWindow: contentLoader

    // "wifi", "bluetooth", "audio", or "" for the notification list. One property rather than a
    // flag per panel: swapping panels would take two writes, and the Loader would build and tear
    // down the notification list between them.
    property string openPanel: ""

    // The Loader's height animates only while panels swap. On open it has no item on the first pass,
    // and its height jumps from zero. Later the notification panel animates its own height, which a
    // second animation would lag behind.
    //
    // `shownPanel` trails `openPanel` so that the flag is up before the Loader changes height.
    property string shownPanel: ""
    property bool swapping: false
    onOpenPanelChanged: {
        root.swapping = true;
        root.shownPanel = root.openPanel;
        swapEnd.restart();
    }

    Timer {
        id: swapEnd
        interval: Appearance.animation.elementMove.duration + 50
        onTriggered: root.swapping = false
    }

    Rectangle {
        id: controlPannel

        // Not `height`: a ColumnLayout assigns its children's height itself, and a binding here
        // fights it on every relayout, which shows as a jump.
        implicitHeight: mainLayout.implicitHeight + root.margins * 2
        // Without a minimum, a ColumnLayout shrinks this card when a detail panel asks for more room
        // than there is. Layout.fillHeight only governs growth. The panel scrolls, so it is the one
        // to give way.
        Layout.minimumHeight: implicitHeight

        radius: root.radius
        color: Appearance.colors.colLayer0
        border.width: 1
        border.color: Appearance.m3colors.m3outlineVariant
        Layout.fillWidth: true

        ColumnLayout {
            id: mainLayout
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.margins
            spacing: 10

            ButtonGroup {
                Layout.fillWidth: true
                spacing: 10

                NetworkToggle {
                    onOpenWifiPanel: {
                        Network.enableWifi();
                        Network.rescanWifi();
                        root.openPanel = "wifi";
                    }
                }

                BluetoothToggle {
                    // Neither the adapter nor discovery is turned on here: the panel's own switch and its
                    // "Pair new device" button control them.
                    onOpenBluetoothPanel: root.openPanel = "bluetooth"
                }
            }

            ButtonGroup {
                Layout.fillWidth: true
                spacing: 10

                PowerProfile {}
                CloudflareWarp {}
                IdleInhibitor {}
                GameMode {}
                SilentNotification {}
                MicToggle {}
            }

            ColumnLayout {
                id: slidersLayout
                Layout.fillWidth: true
                spacing: 20

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    AudioSlider {}

                    RippleButton {
                        Layout.fillHeight: true
                        implicitWidth: 48
                        padding: 0
                        buttonRadius: Appearance.rounding.full
                        toggled: root.openPanel === "audio"
                        colBackground: Appearance.colors.colSecondaryContainer
                        colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                        colRipple: Appearance.colors.colPrimary

                        onClicked: root.openPanel = root.openPanel === "audio" ? "" : "audio"

                        contentItem: Item {
                            MaterialSymbol {
                                anchors.centerIn: parent
                                text: Audio.outputSymbol(Audio.sink)
                                iconSize: 20
                                color: root.openPanel === "audio" ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer
                            }
                        }
                    }
                }

                BrightnessSlider {}
            }
        }
    }

    Loader {
        id: contentLoader
        Layout.fillWidth: true
        // Not filled: the detail panels ask for all of `maxPanelHeight`, but the notification list
        // must be only as tall as what it holds.
        Layout.preferredHeight: item?.implicitHeight ?? 0

        // The only height animation for a swap. The detail panels must not animate their own height as
        // well, or the two animations compound into one sluggish move.
        Behavior on Layout.preferredHeight {
            enabled: root.swapping
            NumberAnimation {
                duration: Appearance.animation.elementMove.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
            }
        }

        sourceComponent: {
            if (root.shownPanel === "wifi")
                return wifiPanelComponent;
            if (root.shownPanel === "bluetooth")
                return bluetoothPanelComponent;
            if (root.shownPanel === "audio")
                return audioPanelComponent;
            return notificationPanelComponent;
        }
    }

    Component {
        id: wifiPanelComponent

        WiFiPanel {
            maxPanelHeight: root.maxPanelHeight
            onClosePanel: {
                root.openPanel = "";
            }
        }
    }

    Component {
        id: bluetoothPanelComponent

        BluetoothPanel {
            maxPanelHeight: root.maxPanelHeight
            onClosePanel: {
                root.openPanel = "";
            }
        }
    }

    Component {
        id: audioPanelComponent

        AudioPanel {
            maxPanelHeight: root.maxPanelHeight
            onClosePanel: {
                root.openPanel = "";
            }
        }
    }

    Component {
        id: notificationPanelComponent

        NotificationPanel {
            maxPanelHeight: root.maxPanelHeight
        }
    }

    // Takes the height that the card and the panel do not use. Otherwise the ColumnLayout spreads
    // the surplus around its rows, and the card moves with the length of the notification list.
    Item {
        Layout.fillHeight: true
    }
}
