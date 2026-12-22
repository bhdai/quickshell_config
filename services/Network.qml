pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import "NetworkParse.js" as NetworkParse

Singleton {
    id: root

    property bool wifi: true
    property bool ethernet: false

    property bool wifiEnabled: false
    property bool wifiScanning: false
    property bool wifiConnecting: connectProc.running
    property WifiAccessPoint wifiConnectTarget
    readonly property list<WifiAccessPoint> wifiNetworks: []
    readonly property WifiAccessPoint active: wifiNetworks.find(n => n.active) ?? null
    property string wifiStatus: "disconnected"
    property var connectionDetails: ({})

    property string networkName: ""
    property int networkStrength
    property string symbol: NetworkParse.pickNetworkSymbol({
        ethernet: root.ethernet,
        wifiEnabled: root.wifiEnabled,
        wifiStatus: root.wifiStatus,
        strength: root.networkStrength
    })

    // Re-exported so that panels reach the NetworkParse.js helpers through qs.services instead of
    // a relative import, which this repo's conventions rule out.
    function sortWifiNetworks(networks: list<WifiAccessPoint>): var {
        return NetworkParse.sortWifiNetworks(networks);
    }

    function visibleWifiNetworks(networks: var, limit: int, expanded: bool): var {
        return NetworkParse.visibleWifiNetworks(networks, limit, expanded);
    }

    function networkSymbol(strength: int): string {
        return NetworkParse.pickNetworkSymbol({
            ethernet: false,
            wifiEnabled: true,
            wifiStatus: "connected",
            strength: strength
        });
    }

    function signalLabel(strength: int): string {
        return NetworkParse.signalLabel(strength);
    }

    function frequencyLabel(mhz: int): string {
        return NetworkParse.frequencyLabel(mhz);
    }

    function securityLabel(security: string): string {
        return NetworkParse.securityLabel(security);
    }

    function meteredLabel(metered: string): string {
        return NetworkParse.meteredLabel(metered);
    }

    function connectionStatusLine(details: var): string {
        return NetworkParse.connectionStatusLine(details);
    }

    function enableWifi(enabled = true): void {
        const cmd = enabled ? "on" : "off";
        enableWifiProc.exec(["nmcli", "radio", "wifi", cmd]);
    }

    function toggleWifi(): void {
        enableWifi(!wifiEnabled);
    }

    function rescanWifi(): void {
        wifiScanning = true;
        rescanProcess.running = true;
    }

    function connectToWifiNetwork(accessPoint: WifiAccessPoint): void {
        accessPoint.askingPassword = false;
        root.wifiConnectTarget = accessPoint;
        connectProc.exec(["nmcli", "dev", "wifi", "connect", accessPoint.ssid]);
    }

    /**
     * Resolves the saved profile behind `ssid` and passes its UUID to `callback`, or "" when the
     * network has never been saved.
     *
     * Profiles are addressed by UUID because a profile's name is only conventionally its SSID,
     * and nmcli acts on the wrong profile silently. The UUID is not cached because a reconnect
     * elsewhere can replace the profile.
     *
     * One lookup Process is shared, so a second request made before the first returns replaces it.
     */
    function withConnectionUuid(ssid: string, callback: var): void {
        connectionUuidProc.ssid = ssid;
        connectionUuidProc.callback = callback;
        connectionUuidProc.exec(["nmcli", "-g", "UUID,NAME,TYPE", "connection", "show"]);
    }

    function disconnectWifiNetwork(): void {
        const ssid = root.active?.ssid ?? "";
        if (!ssid)
            return;
        root.withConnectionUuid(ssid, uuid => {
            if (uuid)
                disconnectProc.exec(["nmcli", "connection", "down", "uuid", uuid]);
        });
    }

    // Deleting the profile also drops the connection.
    function forgetWifiNetwork(ssid: string): void {
        root.withConnectionUuid(ssid, uuid => {
            if (uuid)
                forgetProc.exec(["nmcli", "connection", "delete", "uuid", uuid]);
        });
    }

    function setAutoconnect(ssid: string, enabled: bool): void {
        root.withConnectionUuid(ssid, uuid => {
            if (!uuid)
                return;
            autoconnectProc.ssid = ssid;
            autoconnectProc.exec(["nmcli", "connection", "modify", "uuid", uuid, "connection.autoconnect", enabled ? "yes" : "no"]);
        });
    }

    /**
     * Opens NetworkManager's editor on the saved profile for `ssid`, or on its connection list
     * when there is no such profile. Detached so that a config reload does not close the window.
     */
    function openConnectionEditor(ssid = ""): void {
        if (!ssid) {
            Quickshell.execDetached(["nm-connection-editor"]);
            return;
        }
        root.withConnectionUuid(ssid, uuid => {
            Quickshell.execDetached(uuid ? ["nm-connection-editor", "-e", uuid] : ["nm-connection-editor"]);
        });
    }

    // Called by the Wi-Fi detail subpage when it opens, not by update().
    function refreshConnectionDetails(ssid: string): void {
        root.withConnectionUuid(ssid, uuid => {
            if (!uuid) {
                root.connectionDetails = ({});
                return;
            }
            // The MAC belongs to the interface, which only the first command's output names, so the
            // second lists every device.
            detailsProc.exec(["sh", "-c", "nmcli -t -f connection.autoconnect,connection.metered,GENERAL.DEVICES,GENERAL.STATE,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS connection show uuid \"$1\"; nmcli -t -f GENERAL.DEVICE,GENERAL.HWADDR device show", "sh", uuid]);
        });
    }

    Process {
        id: connectionUuidProc

        property string ssid
        property var callback

        environment: ({
                LANG: "C",
                LC_ALL: "C"
            })
        stdout: StdioCollector {
            onStreamFinished: {
                connectionUuidProc.callback(NetworkParse.findWifiConnectionUuid(text, connectionUuidProc.ssid));
            }
        }
    }

    Process {
        id: detailsProc

        environment: ({
                LANG: "C",
                LC_ALL: "C"
            })
        stdout: StdioCollector {
            onStreamFinished: {
                root.connectionDetails = NetworkParse.parseConnectionDetails(text);
            }
        }
    }

    Process {
        id: forgetProc
        onExited: getNetworks.running = true
    }

    Process {
        id: autoconnectProc

        property string ssid

        // Reads back what NetworkManager stored instead of assuming the write took effect.
        onExited: root.refreshConnectionDetails(ssid)
    }

    function changePassword(network: WifiAccessPoint, password: string, username = ""): void {
        // TODO: enterprise wifi with username
        network.askingPassword = false;
        root.wifiConnectTarget = network;
        root.withConnectionUuid(network.ssid, uuid => {
            if (!uuid) {
                changePasswordProc.reconnect();
                return;
            }
            changePasswordProc.password = password;
            changePasswordProc.exec(["nmcli", "connection", "edit", "uuid", uuid]);
        });
    }

    Process {
        id: enableWifiProc
    }

    Process {
        id: connectProc
        environment: ({
                LANG: "C",
                LC_ALL: "C"
            })
        stdout: SplitParser {
            onRead: line => {
                getNetworks.running = true;
            }
        }
        stderr: SplitParser {
            onRead: line => {
                if (root.wifiConnectTarget && line.includes("Secrets were required")) {
                    root.wifiConnectTarget.askingPassword = true;
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (root.wifiConnectTarget)
                root.wifiConnectTarget.askingPassword = (exitCode !== 0);
            root.wifiConnectTarget = null;
        }
    }

    Process {
        id: disconnectProc
        stdout: SplitParser {
            onRead: getNetworks.running = true
        }
    }

    Process {
        id: changePasswordProc

        property string password

        function reconnect(): void {
            connectProc.running = false;
            connectProc.running = true;
        }

        // The password goes through nmcli's editor on stdin because `connection modify` would
        // take it as an argument, and /proc shows every process's arguments to every user.
        stdinEnabled: true
        onStarted: {
            write(`set wifi-sec.psk ${changePasswordProc.password}\nsave persistent\nquit\n`);
            changePasswordProc.password = "";
        }
        // The editor echoes its input to stdout, so it is drained rather than logged.
        stdout: SplitParser {}
        onExited: reconnect()
    }

    Process {
        id: rescanProcess
        command: ["nmcli", "dev", "wifi", "list", "--rescan", "yes"]
        stdout: SplitParser {
            onRead: {
                wifiScanning = false;
                getNetworks.running = true;
            }
        }
    }

    function update() {
        updateConnectionType.startCheck();
        wifiStatusProcess.running = true;
        updateNetworkName.running = true;
        updateNetworkStrength.running = true;
    }

    Process {
        id: subscriber
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: updateDelay.start()
        }
    }

    // One connection change arrives as a burst of monitor lines. start() leaves a running timer
    // alone, so a burst costs one update and a steady stream still cannot postpone it forever.
    Timer {
        id: updateDelay
        interval: 200
        onTriggered: root.update()
    }

    Process {
        id: updateConnectionType
        property string buffer
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE d status && nmcli -t -f CONNECTIVITY g"]
        running: true
        function startCheck() {
            buffer = "";
            updateConnectionType.running = true;
        }
        stdout: SplitParser {
            onRead: data => {
                updateConnectionType.buffer += data + "\n";
            }
        }
        onExited: (exitCode, exitStatus) => {
            const status = NetworkParse.parseConnectionStatus(updateConnectionType.buffer);
            root.wifiStatus = status.wifiStatus;
            root.ethernet = status.ethernet;
            root.wifi = status.wifi;
        }
    }

    Process {
        id: updateNetworkName
        command: ["sh", "-c", "nmcli -t -f NAME c show --active | head -1"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                root.networkName = data;
            }
        }
    }

    Process {
        id: updateNetworkStrength
        running: true
        // Without `--rescan no` nmcli may scan first, holding the radio and this read for seconds.
        command: ["sh", "-c", "nmcli -f IN-USE,SIGNAL,SSID device wifi list --rescan no | awk '/^[*]/{if (NR!=1) {print $2}}'"]
        stdout: SplitParser {
            onRead: data => {
                root.networkStrength = parseInt(data);
            }
        }
    }

    Process {
        id: wifiStatusProcess
        command: ["nmcli", "radio", "wifi"]
        Component.onCompleted: running = true
        environment: ({
                LANG: "C",
                LC_ALL: "C"
            })
        stdout: StdioCollector {
            onStreamFinished: {
                root.wifiEnabled = text.trim() === "enabled";
            }
        }
    }

    Process {
        id: getNetworks
        running: true
        command: ["nmcli", "-g", "ACTIVE,SIGNAL,FREQ,SSID,BSSID,SECURITY", "d", "w"]
        environment: ({
                LANG: "C",
                LC_ALL: "C"
            })
        stdout: StdioCollector {
            onStreamFinished: {
                const wifiNetworks = NetworkParse.parseWifiNetworks(text);

                const rNetworks = root.wifiNetworks;

                const destroyed = rNetworks.filter(rn => !wifiNetworks.find(n => n.frequency === rn.frequency && n.ssid === rn.ssid && n.bssid === rn.bssid));
                for (const network of destroyed)
                    rNetworks.splice(rNetworks.indexOf(network), 1).forEach(n => n.destroy());

                for (const network of wifiNetworks) {
                    const match = rNetworks.find(n => n.frequency === network.frequency && n.ssid === network.ssid && n.bssid === network.bssid);
                    if (match) {
                        match.lastIpcObject = network;
                    } else {
                        rNetworks.push(apComp.createObject(root, {
                            lastIpcObject: network
                        }));
                    }
                }
            }
        }
    }

    Component {
        id: apComp

        WifiAccessPoint {}
    }
}
