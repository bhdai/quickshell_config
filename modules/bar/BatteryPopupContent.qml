import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.services
import qs.modules.common

/// The battery popup's card. The charge targets are left out when TLP has no limit configured.
Rectangle {
    id: root

    readonly property int padding: 20

    readonly property string statusText: {
        if (ChargeLimit.pending)
            return "Waiting for password…";
        if (ChargeLimit.failed)
            return "Couldn't change the charge limit";
        if (Battery.chargeState === UPowerDeviceState.FullyCharged || Battery.percentage >= 1)
            return "Fully charged";
        if (Battery.isCharging) {
            const time = ChargeLimit.formatTimeTo(ChargeLimit.target);
            return time === "" ? "Charging" : `${time} to ${Math.round(ChargeLimit.target * 100)}%`;
        }
        // A bare "not charging" beside a full-looking battery would read as a fault.
        if (Battery.isPluggedIn)
            return ChargeLimit.available && !ChargeLimit.lifted ? `Holding at the ${Math.round(ChargeLimit.limit * 100)}% limit` : "Plugged in";
        return Battery.timeToEmpty > 0 ? `${ChargeLimit.formatDuration(Battery.timeToEmpty)} left` : "On battery";
    }

    readonly property string detailText: {
        const parts = [`${Battery.energyRate.toFixed(1)} W`];
        if (Battery.health > 0)
            parts.push(`${Math.round(Battery.health)}% health`);
        parts.push(`up ${Time.uptime}`);
        return parts.join("  ·  ");
    }

    implicitHeight: layout.implicitHeight + padding * 2
    radius: 28
    color: Appearance.colors.colLayer0
    border.width: 1
    border.color: Appearance.m3colors.m3outlineVariant

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.padding
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: Math.round(Battery.percentage * 100) + "%"
                color: Appearance.colors.colOnLayer0
                font.family: Appearance.font.family.main
                font.pixelSize: 32
                font.weight: Font.Bold
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: root.statusText
                    color: ChargeLimit.failed ? Appearance.colors.colError : Appearance.colors.colOnLayer0
                    font.family: Appearance.font.family.main
                    font.pixelSize: Appearance.font.pixelSize.smallPlus
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: root.detailText
                    color: Appearance.colors.colOnSurfaceVariant
                    font.family: Appearance.font.family.main
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    elide: Text.ElideRight
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: ChargeLimit.available

            BatteryTargetCard {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                goal: ChargeLimit.limit
                selected: !ChargeLimit.lifted
                label: "Everyday"
                symbol: "shield"
                onClicked: ChargeLimit.setLifted(false)
            }

            BatteryTargetCard {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                goal: 1
                selected: ChargeLimit.lifted
                label: "Until reboot"
                symbol: "bolt"
                onClicked: ChargeLimit.setLifted(true)
            }
        }
    }
}
