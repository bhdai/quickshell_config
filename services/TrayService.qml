pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import qs.modules.common.functions
import qs.modules.common.widgets

/// Splits the tray into the apps pinned to the bar and the ones hidden behind its overflow button.
Singleton {
    id: root

    readonly property var pinnedItems: SystemTray.items.values.filter(item => root.isPinned(item.id))
    readonly property var unpinnedItems: SystemTray.items.values.filter(item => !root.isPinned(item.id))
    readonly property bool unpinnedNeedsAttention: unpinnedItems.some(item => item.status === Status.NeedsAttention)

    function isPinned(itemId: string): bool {
        return stateAdapter.pinnedIds.includes(itemId.toLowerCase());
    }

    function togglePin(itemId: string): void {
        const id = itemId.toLowerCase();
        stateAdapter.pinnedIds = root.isPinned(id) ? stateAdapter.pinnedIds.filter(pinned => pinned !== id) : [...stateAdapter.pinnedIds, id];
        stateFile.writeAdapter();
    }

    FileView {
        id: stateFile

        path: FileUtils.trimFileProtocol(`${Directories.state}/user/tray.json`)
        blockLoading: true
        atomicWrites: true
        // The file does not exist until something is pinned or hidden.
        printErrors: false

        adapter: JsonAdapter {
            id: stateAdapter
            // Lowercase item ids. These defaults apply until the first change is saved.
            property list<string> pinnedIds: ["fcitx", "librepods", "windscribe2"]
        }

        onSaveFailed: error => console.warn("TrayService: failed to save pins:", FileViewError.toString(error))
    }
}
