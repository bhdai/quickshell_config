import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.modules.mediaControls
import qs.modules.common
import qs.modules.common.widgets

MouseArea {
    id: root
    implicitWidth: backgroundRect.implicitWidth
    implicitHeight: 30
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton

    property var activePlayer: null

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton) {
            mediaControls.isOpen = !mediaControls.isOpen;
        }
    }

    function updateActivePlayer() {
        const playingPlayer = Mpris.players.values.find(p => p.playbackState === MprisPlaybackState.Playing);
        if (playingPlayer) {
            root.activePlayer = playingPlayer;
            return;
        }

        root.activePlayer = Mpris.players.values[0] || null;
    }

    function cleanTitle(title) {
        if (!title)
            return "Unknown Title";

        let cleaned = title.replace(/^\s*\(.+?\)\s*/, '');
        cleaned = cleaned.replace(/^\s*\[.+?\]\s*/, '');

        return cleaned.trim() || title;
    }

    Component.onCompleted: updateActivePlayer()

    Connections {
        target: Mpris.players
        function onObjectInsertedPost() {
            updateActivePlayer();
        }
        function onObjectRemovedPost() {
            updateActivePlayer();
        }
    }

    Instantiator {
        model: Mpris.players

        Connections {
            target: modelData
            function onPlaybackStateChanged() {
                updateActivePlayer();
            }
            function onTrackChanged() {
                updateActivePlayer();
            }
        }
    }

    // MPRIS does not notify as the position advances, so bindings on it have to be re-evaluated.
    Timer {
        running: root.activePlayer?.playbackState === MprisPlaybackState.Playing
        interval: 1000
        repeat: true
        onTriggered: root.activePlayer?.positionChanged()
    }

    visible: !!activePlayer

    WrapperRectangle {
        id: backgroundRect
        implicitHeight: 30
        color: mediaControls.isOpen ? Appearance.colors.colPrimary : (root.containsMouse ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer1)
        radius: 15

        Behavior on color {
            ColorAnimation {
                duration: 150
                easing.type: Easing.OutQuad
            }
        }

        leftMargin: 10
        rightMargin: 10

        RowLayout {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            MouseArea {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: circularProgress.implicitSize
                implicitHeight: circularProgress.implicitSize
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    mouse.accepted = true;
                    if (root.activePlayer) {
                        root.activePlayer.togglePlaying();
                    }
                }

                ClippedFilledCircularProgress {
                    id: circularProgress
                    anchors.fill: parent
                    implicitSize: 20
                    lineWidth: 2
                    value: root.activePlayer ? (root.activePlayer.position / root.activePlayer.length) : 0
                    colPrimary: mediaControls.isOpen ? Appearance.m3colors.m3onPrimaryFixed : Appearance.colors.colOnLayer0
                    enableAnimation: false

                    Item {
                        anchors.centerIn: parent
                        width: circularProgress.implicitSize
                        height: circularProgress.implicitSize

                        MaterialSymbol {
                            anchors.centerIn: parent
                            fill: 1
                            text: root.activePlayer?.isPlaying ? "pause" : "music_note"
                            iconSize: Appearance.font.pixelSize.normal
                            color: mediaControls.isOpen ? Appearance.m3colors.m3onPrimaryFixed : Appearance.colors.colOnLayer0

                            Behavior on color {
                                ColorAnimation {
                                    duration: 150
                                    easing.type: Easing.OutQuad
                                }
                            }
                        }
                    }
                }
            }

            Text {
                id: titleText
                textFormat: Text.PlainText
                text: activePlayer ? cleanTitle(activePlayer.trackTitle) : ""
                color: mediaControls.isOpen ? Appearance.m3colors.m3onPrimaryFixed : Appearance.colors.colOnLayer0
                font.pixelSize: 12

                elide: Text.ElideRight

                Layout.alignment: Qt.AlignVCenter

                Layout.maximumWidth: 200

                Behavior on color {
                    ColorAnimation {
                        duration: 150
                        easing.type: Easing.OutQuad
                    }
                }
            }

            Rectangle {
                width: 1
                implicitHeight: parent.height * 0.6
                color: mediaControls.isOpen ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
                opacity: 0.5
                visible: titleText.text && artistText.text
                Layout.alignment: Qt.AlignVCenter

                Behavior on color {
                    ColorAnimation {
                        duration: 150
                        easing.type: Easing.OutQuad
                    }
                }
            }

            Text {
                id: artistText
                textFormat: Text.PlainText
                text: activePlayer ? (activePlayer.trackArtist || "Unknown Artist") : ""
                color: mediaControls.isOpen ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
                font.pixelSize: 12

                elide: Text.ElideRight

                Layout.alignment: Qt.AlignVCenter

                Layout.maximumWidth: 100

                Behavior on color {
                    ColorAnimation {
                        duration: 150
                        easing.type: Easing.OutQuad
                    }
                }
            }
        }
    }

    Tooltip {
        target: root
        side: Tooltip.Side.Below
        variant: TooltipContainer.Variant.Rich
        active: root.activePlayer !== null
        subhead: root.activePlayer ? root.cleanTitle(root.activePlayer.trackTitle) : ""
        text: root.activePlayer ? (root.activePlayer.trackArtist || "Unknown Artist") : ""
    }

    MediaControls {
        id: mediaControls
        anchorItem: root
    }
}
