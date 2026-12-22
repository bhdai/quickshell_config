//@ pragma UseQApplication
import Quickshell
import qs.modules.bar
import qs.modules.launcher
import qs.modules.lock
import qs.modules.notificationPopup
import qs.modules.OSD
import qs.modules.sessionScreen
import qs.modules.wallpaper
import qs.services

ShellRoot {
    // While the screen is locked, do not add, remove or reorder the items in this list. A reload
    // matches objects to the old generation by their index among their siblings, never by id, so
    // reshaping the list orphans the WlSessionLock and leaves the session locked with no client.
    // Editing the contents of any file, this one included, is safe. AGENTS.md covers recovery and
    // how to develop the lock in a nested compositor.

    property var brightness: Brightness
    property var gameMode: GamingModeService
    property var warp: WarpService
    property var materialTheme: MaterialThemeLoader
    property var screenZoom: ScreenZoom
    property var powerProfile: PowerProfileService
    property var session: Session

    property var _appSearch: AppSearch
    property var _cliphist: Cliphist
    property var _emojis: Emojis
    property var _launcherSearch: LauncherSearch

    property bool enableNotificationPopup: true
    property bool enableOSD: true

    Bar {}

    Launcher {}

    SessionScreen {}

    LazyLoader {
        active: enableNotificationPopup
        Popups {}
    }

    LazyLoader {
        active: enableOSD
        OSD {}
    }

    LockModule {}

    WallpaperModule {}
}
