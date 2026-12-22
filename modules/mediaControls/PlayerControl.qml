import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item {
    id: playerController
    required property MprisPlayer player

    property var artUrl: player?.trackArtUrl
    property string artDownloadLocation: Directories.coverArt
    // The download script appends the extension, which depends on the actual file content.
    property string artFileBase: Qt.md5(artUrl || "")
    property string artFilePath: ""
    property color artDominantColor: ColorUtils.mix((colorQuantizer?.colors[0] ?? basePrimary), baseSecondaryContainer, 0.8) || baseSecondaryContainer
    property bool downloaded: false
    property real radius: 12
    property real contentPadding
    property real artRounding
    property int progressBarHeight: 24

    property color basePrimary: Appearance.m3colors.m3primary
    property color baseSecondaryContainer: Appearance.m3colors.m3secondaryContainer

    component TrackChangeButton: RippleButton {
        implicitWidth: 32
        implicitHeight: 32
        buttonRadius: 16

        required property var iconName
        colBackground: ColorUtils.transparentize(blendedColors.colSecondaryContainer, 1)
        colBackgroundHover: blendedColors.colSecondaryContainerHover
        colRipple: blendedColors.colSecondaryContainerActive

        contentItem: MaterialSymbol {
            anchors.centerIn: parent
            iconSize: 24
            fill: 1
            color: blendedColors.colOnSecondaryContainer
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: iconName

            Behavior on color {
                ColorAnimation {
                    duration: 200
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animation.expressiveEffects
                }
            }
        }
    }

    // Avoids duplicate downloads during rapid track changes, and lets properties that depend on
    // artUrl update before the download command is built.
    Timer {
        id: artUrlDebouncer
        interval: 200
        repeat: false
        onTriggered: {
            const rawUrl = playerController.artUrl;
            if (rawUrl.length === 0) {
                playerController.artDominantColor = "#3d3d3d";
                return;
            }

            coverArtDownloader.command = [
                FileUtils.trimFileProtocol(Quickshell.shellPath("scripts/fetch-cover-art.sh")),
                rawUrl,
                `${artDownloadLocation}/${artFileBase}`
            ];
            coverArtDownloader.running = true;
        }
    }

    onArtUrlChanged: {
        // Clears the old art right away, which also prevents "Cannot open" errors.
        playerController.downloaded = false;
        playerController.artFilePath = "";
        coverArtDownloader.running = false;

        artUrlDebouncer.restart();
    }

    Process {
        id: coverArtDownloader

        stdout: SplitParser {
            onRead: data => {
                const path = data.trim();
                // A stopped download can still deliver a line it had already written, after the track
                // has changed.
                if (path.startsWith(`${artDownloadLocation}/${artFileBase}.`)) {
                    playerController.artFilePath = path;
                    playerController.downloaded = true;
                }
            }
        }

        onExited: exitCode => {
            // 143 means the script was stopped for a newer track.
            if (exitCode !== 0 && exitCode !== 143)
                console.warn("PlayerControl: Art download failed with exit code", exitCode);
        }
    }

    ColorQuantizer {
        id: colorQuantizer
        source: playerController.downloaded ? Qt.resolvedUrl(artFilePath) : ""
        depth: 0 // Single dominant color
        rescaleSize: 1
    }

    AdaptedMaterialScheme {
        id: blendedColors
        sourceColor: artDominantColor
    }

    Timer {
        running: playerController.player?.playbackState == MprisPlaybackState.Playing
        interval: 1000
        repeat: true
        onTriggered: playerController.player.positionChanged()
    }

    function formatTime(seconds) {
        if (!seconds || isNaN(seconds))
            return "0:00";
        let minutes = Math.floor(seconds / 60);
        let secs = Math.floor(seconds % 60);
        return `${minutes}:${secs.toString().padStart(2, '0')}`;
    }

    function cleanTitle(title) {
        if (!title)
            return "Unknown Title";
        let cleaned = title.replace(/^\s*\(.+?\)\s*/, '');
        cleaned = cleaned.replace(/^\s*\[.+?\]\s*/, '');
        return cleaned.trim() || title;
    }

    Rectangle {
        id: background
        anchors.fill: parent
        color: blendedColors.colLayer0
        radius: playerController.radius

        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: background.width
                height: background.height
                radius: background.radius
            }
        }

        Image {
            id: blurredArt
            anchors.fill: parent
            source: playerController.downloaded ? Qt.resolvedUrl(artFilePath) : ""
            sourceSize.width: background.width
            sourceSize.height: background.height
            fillMode: Image.PreserveAspectCrop
            cache: true
            antialiasing: true
            asynchronous: true

            layer.enabled: true
            layer.effect: MultiEffect {
                source: blurredArt
                blurEnabled: true
                blur: 0.5
                blurMax: 100
                saturation: 0.2
            }

            Rectangle {
                anchors.fill: parent
                color: ColorUtils.transparentize(blendedColors.colLayer0, 0.3)
                radius: playerController.radius
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: playerController.contentPadding
            spacing: 15

            Rectangle {
                id: artBackground
                Layout.fillHeight: true
                implicitWidth: height
                radius: playerController.artRounding
                clip: true
                color: "transparent"

                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: artBackground.width
                        height: artBackground.height
                        radius: artBackground.radius
                    }
                }

                StyledImage {
                    id: mediaArt
                    anchors.fill: parent
                    property int size: parent.height
                    source: playerController.downloaded ? Qt.resolvedUrl(artFilePath) : ""
                    fillMode: Image.PreserveAspectCrop
                    cache: true
                    antialiasing: true

                    width: size
                    height: size
                    sourceSize.width: size
                    sourceSize.height: size
                }
            }

            ColumnLayout {
                Layout.fillHeight: true
                spacing: 2

                Text {
                    id: trackTitle
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: blendedColors.colOnLayer0
                    elide: Text.ElideRight
                    text: cleanTitle(playerController.player?.trackTitle) || "Untitled"
                }

                Text {
                    id: trackArtist
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    font.pixelSize: 13
                    color: blendedColors.colSubtext
                    elide: Text.ElideRight
                    text: playerController.player?.trackArtist || "Unknown Artist"
                }

                Item {
                    Layout.fillHeight: true
                }

                Item {
                    Layout.fillWidth: true
                    implicitHeight: trackTime.implicitHeight + sliderRow.implicitHeight

                    Text {
                        id: trackTime
                        anchors.bottom: sliderRow.top
                        anchors.bottomMargin: 5
                        anchors.left: parent.left
                        font.pixelSize: 13
                        color: blendedColors.colSubtext
                        text: `${formatTime(playerController.player?.position)} / ${formatTime(playerController.player?.length)}`
                        elide: Text.ElideRight
                    }

                    RippleButton {
                        id: playPauseButton
                        anchors.right: parent.right
                        anchors.bottom: sliderRow.top
                        anchors.bottomMargin: 5
                        property real size: 44
                        implicitWidth: size
                        implicitHeight: size
                        downAction: () => playerController.player.togglePlaying()

                        buttonRadius: playerController.player?.isPlaying ? 16 : size / 2
                        colBackground: playerController.player?.isPlaying ? blendedColors.colPrimary : blendedColors.colSecondaryContainer
                        colBackgroundHover: playerController.player?.isPlaying ? blendedColors.colPrimaryHover : blendedColors.colSecondaryContainerHover
                        colRipple: playerController.player?.isPlaying ? blendedColors.colPrimaryActive : blendedColors.colSecondaryContainerActive

                        contentItem: MaterialSymbol {
                            iconSize: 28
                            fill: 1
                            color: playerController.player?.isPlaying ? blendedColors.colOnPrimary : blendedColors.colOnSecondaryContainer
                            text: playerController.player?.isPlaying ? "pause" : "play_arrow"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter

                            Behavior on color {
                                ColorAnimation {
                                    duration: 200
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.animation.expressiveEffects
                                }
                            }
                        }
                    }

                    RowLayout {
                        id: sliderRow
                        anchors {
                            bottom: parent.bottom
                            left: parent.left
                            right: parent.right
                        }

                        TrackChangeButton {
                            iconName: "skip_previous"
                            onClicked: playerController.player?.previous()
                        }

                        Item {
                            id: progressBarContainer
                            Layout.fillWidth: true
                            implicitHeight: Math.max(sliderLoader.implicitHeight, progressBarLoader.implicitHeight)

                            Loader {
                                id: sliderLoader
                                anchors.fill: parent
                                active: playerController.player?.canSeek ?? false
                                sourceComponent: StyledSlider {
                                    showTooltip: false
                                    configuration: StyledSlider.Configuration.Wavy
                                    highlightColor: blendedColors.colPrimary
                                    trackColor: blendedColors.colSecondaryContainer
                                    handleColor: blendedColors.colPrimary
                                    dotColor: blendedColors.colOnSecondaryContainer
                                    dotColorHighlighted: blendedColors.colOnPrimary
                                    wavy: playerController.player?.isPlaying ?? false
                                    value: playerController.player?.position / playerController.player?.length
                                    onMoved: {
                                        playerController.player.position = value * playerController.player.length;
                                    }
                                }
                            }

                            Loader {
                                id: progressBarLoader
                                anchors {
                                    verticalCenter: parent.verticalCenter
                                    left: parent.left
                                    right: parent.right
                                }
                                active: !(playerController.player?.canSeek ?? false)
                                sourceComponent: StyledProgressBar {
                                    implicitHeight: valueBarHeight
                                    wavy: playerController.player?.isPlaying
                                    highlightColor: blendedColors.colPrimary
                                    trackColor: blendedColors.colSecondaryContainer
                                    value: playerController.player?.position / playerController.player?.length
                                }
                            }
                        }

                        TrackChangeButton {
                            iconName: "skip_next"
                            onClicked: playerController.player?.next()
                        }
                    }
                }
            }
        }
    }
}
