import QtQuick
import QtQuick.Controls as QQC2

pragma ComponentBehavior: Bound

// An action named and bound like Kwi's (src/kpart/Part.cpp), so overrides from Kwi's settings in kwirc apply here too.
QQC2.Action {
    id: action
    required property string name
    // Overrides by Kwi action name: lists of key sequences.
    required property var shortcuts
    property list<var> defaultKeys
    readonly property list<var> keys: shortcuts[name] ?? defaultKeys
    // An Action takes one shortcut, so a Shortcut handles the rest.
    shortcut: keys[0] ?? ""
    readonly property Shortcut alternates: Shortcut {
        sequences: action.keys.slice(1)
        onActivated: action.trigger()
    }
}
