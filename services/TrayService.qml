pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Singleton {
    id: root

    // Compared with the lowercased item id, so entries must be lowercase.
    readonly property var pinnedIds: ["fcitx", "librepods", "windscribe2"]

    readonly property var pinnedItems: SystemTray.items.values.filter(item =>
        pinnedIds.includes(item.id.toLowerCase())
    )

    readonly property var unpinnedItems: SystemTray.items.values.filter(item =>
        !pinnedIds.includes(item.id.toLowerCase())
    )

    function isPinned(itemId: string): bool {
        return pinnedIds.includes(itemId.toLowerCase())
    }
}
