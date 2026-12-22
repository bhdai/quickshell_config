import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

/**
 * The frame shared by the control center's detail panels. The panel's own content goes in the
 * default slot, which is an Item: anchor to `parent`.
 *
 * The owning panel paints the background, because it is translucent and has to be shared with
 * any subpage. The owner also holds the switch state: `switchToggled()` asks it to change what
 * `switchChecked` reads.
 */
Item {
    id: root

    property string title
    property string subtitle
    property bool scanning: false
    property string switchLabel
    property bool switchChecked: false

    default property alias content: contentArea.data
    // The panel's own footer action, left of Done.
    property Component footerLeading: null

    signal switchToggled
    signal done

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 15
        spacing: 10

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.title
            color: Appearance.colors.colOnLayer0
            font.pixelSize: Appearance.font.pixelSize.larger
            font.bold: true
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            text: root.subtitle
            color: Appearance.colors.colSubtext
            font.pixelSize: Appearance.font.pixelSize.smaller
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }

        ScanIndicator {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: root.width * 0.44
            Layout.topMargin: 4
            Layout.bottomMargin: 4
            scanning: root.scanning
        }

        SwitchRow {
            Layout.fillWidth: true
            label: root.switchLabel
            checked: root.switchChecked
            onToggled: root.switchToggled()
        }

        Item {
            id: contentArea
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Loader {
                Layout.alignment: Qt.AlignVCenter
                sourceComponent: root.footerLeading
            }

            Item {
                Layout.fillWidth: true
            }

            RippleButton {
                id: doneButton

                implicitHeight: 40
                implicitWidth: 90
                padding: 0
                buttonRadius: Appearance.rounding.full
                colBackground: Appearance.colors.colPrimary
                colBackgroundHover: Appearance.colors.colPrimaryHover
                colRipple: Appearance.colors.colPrimaryActive

                contentItem: Text {
                    text: "Done"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.bold: true
                    color: Appearance.colors.colOnPrimary
                }

                onClicked: root.done()
            }
        }
    }
}
