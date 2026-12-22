import Quickshell
import QtQuick
import qs.modules.lock
import qs.services

/**
 * Builds the status cluster with UPower unreachable: it must still appear, with the network
 * icon taking width. It sits in a window because QtQuick.Layouts only recomputes an implicit
 * size on a polish pass, and an item no window owns is never polished. Without one, a cluster
 * that lays out to nothing would still pass.
 */
ShellRoot {
    FloatingWindow {
        implicitWidth: 800
        implicitHeight: 200
        visible: true

        LockStatusCluster {
            id: cluster
        }

        Timer {
            interval: 500
            running: true
            onTriggered: {
                console.log(`LOCK_STATUS_CLUSTER battery=${Battery.available} width=${Math.round(cluster.implicitWidth)} symbol=${Network.symbol}`);
                Qt.quit();
            }
        }
    }
}
