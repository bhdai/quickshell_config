import Quickshell
import Quickshell.Wayland
import qs.services

/**
 * Hosts the shell's only WlSessionLock. `secure` comes from a process-global static, so with a
 * second one anywhere both would report secure whenever either is.
 *
 * There is no reloadableId because it would not help: a reload matches objects by index and never
 * consults the id. What keeps the lock across a reload is the persisted state in `Lock`.
 */
Scope {
    WlSessionLock {
        id: sessionLock

        // Never call `unlock()` or write to `locked`. `unlock()` is a private slot that leaks into the
        // metaobject and desyncs this binding, and a write destroys the binding for good, after which
        // nothing locks again.
        locked: Lock.lockRequested

        onLockedChanged: Lock.reportLocked(sessionLock.locked)
        onSecureChanged: Lock.reportSecure(sessionLock.secure)

        // If this component fails to produce a WlSessionLockSurface, Quickshell aborts
        // the lock — a QML error in here is an unlock path.
        surface: LockSurface {}
    }
}
