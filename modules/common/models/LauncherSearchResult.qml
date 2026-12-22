import QtQuick
import Quickshell

QtObject {
    enum IconType {
        Material,
        Text,
        System,
        Asset,
        None
    }
    enum FontType {
        Normal,
        Monospace
    }

    property string type: ""
    property var fontType: LauncherSearchResult.FontType.Normal
    property string name: ""
    property string rawValue: ""
    property string iconName: ""
    property var iconType: LauncherSearchResult.IconType.None
    property string verb: ""
    property bool blurImage: false
    property var execute: () => {
        print("Not implemented");
    }
    property var actions: []

    // For desktop entry results.
    property string id: ""
    property bool shown: true
    property string comment: ""
    property bool runInTerminal: false
    property string genericName: ""
    property list<string> keywords: []

    property string category: type
}
