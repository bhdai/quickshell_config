pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.widgets

// Applies the matugen-generated colors.json to Appearance.m3colors at runtime. While the file
// is missing or malformed, the palette already in effect stays.
Singleton {
    id: root

    // Absolute path without a "file://" prefix.
    property string filePath: Directories.generatedMaterialThemePath

    function reapplyTheme(): void {
        themeFileView.reload();
    }

    // Expects a flat object with snake_case keys: "on_primary" sets m3colors.m3onPrimary.
    function applyColors(fileContent: string): void {
        let palette;
        try {
            palette = JSON.parse(fileContent);
        } catch (e) {
            console.warn("MaterialThemeLoader: failed to parse colors.json —", e);
            return;
        }

        for (const snakeKey in palette) {
            const camelKey = snakeKey.replace(/_([a-z])/g, (g) => g[1].toUpperCase());
            const m3Key = `m3${camelKey}`;
            Appearance.m3colors[m3Key] = palette[snakeKey];
        }
    }

    Connections {
        target: Wallpaper
        function onPaletteGenerated(): void {
            root.reapplyTheme();
        }
    }

    FileView {
        id: themeFileView
        path: Qt.resolvedUrl(root.filePath)
        watchChanges: true

        // Delayed because an immediate read can catch a partial write.
        onFileChanged: delayedFileRead.restart()

        onLoaded: root.applyColors(themeFileView.text())

        onLoadFailed: {
            console.warn("MaterialThemeLoader: colors.json not found, using default palette");
        }
    }

    Timer {
        id: delayedFileRead
        interval: 100
        repeat: false

        onTriggered: themeFileView.reload()
    }
}
