import QtQuick
import org.kde.ki18n
import org.kde.kwi.terminal as Kwi

pragma ComponentBehavior: Bound

// Window-wide shortcuts; menu items and buttons reuse these, so the menu shows the key sequence.
// An Item, not a QtObject: qmllint rejects custom types in a QML-declared default property.
Item {
    id: actions

    // Overrides by Kwi action name: lists of key sequences.
    required property var shortcuts
    required property Kwi.Terminal terminal

    signal newTabRequested()
    signal switchTabRequested(step: int)

    readonly property alias copy: copyAction
    readonly property alias paste: pasteAction
    readonly property alias newTab: newTabAction
    readonly property alias closeTab: closeTabAction

    KwiAction {
        id: copyAction
        shortcuts: actions.shortcuts
        name: "edit_copy"
        text: KI18n.i18nc("@action:inmenu", "Copy")
        icon.name: "edit-copy"
        defaultKeys: ["Ctrl+Shift+C"]
        onTriggered: actions.terminal?.view?.copy()
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "copy-output"
        text: KI18n.i18nc("@action", "Copy Last Command Output")
        icon.name: "edit-copy"
        onTriggered: actions.terminal?.view?.copyCommandOutput()
    }
    KwiAction {
        id: pasteAction
        shortcuts: actions.shortcuts
        name: "edit_paste"
        text: KI18n.i18nc("@action:inmenu", "Paste")
        icon.name: "edit-paste"
        defaultKeys: ["Ctrl+Shift+V", "Shift+Ins"]
        onTriggered: actions.terminal?.view?.paste()
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "paste-selection"
        text: KI18n.i18nc("@action", "Paste Selection")
        icon.name: "edit-paste"
        defaultKeys: ["Ctrl+Shift+Ins"]
        onTriggered: actions.terminal?.view?.pasteSelection()
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "edit_select_all"
        text: KI18n.i18nc("@action", "Select All")
        icon.name: "edit-select-all"
        onTriggered: actions.terminal?.view?.selectAll()
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "scroll_line_up"
        text: KI18n.i18nc("@action", "Scroll Up One Line")
        icon.name: "go-up"
        defaultKeys: ["Shift+Up"]
        onTriggered: actions.terminal?.view?.scrollLines(-1)
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "scroll_line_down"
        text: KI18n.i18nc("@action", "Scroll Down One Line")
        icon.name: "go-down"
        defaultKeys: ["Shift+Down"]
        onTriggered: actions.terminal?.view?.scrollLines(1)
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "scroll_page_up"
        text: KI18n.i18nc("@action", "Scroll Up One Page")
        icon.name: "go-up"
        defaultKeys: ["Shift+PgUp"]
        onTriggered: actions.terminal?.view?.scrollPages(-1)
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "scroll_page_down"
        text: KI18n.i18nc("@action", "Scroll Down One Page")
        icon.name: "go-down"
        defaultKeys: ["Shift+PgDown"]
        onTriggered: actions.terminal?.view?.scrollPages(1)
    }
    // TODO: search (Kwi's edit_find Ctrl+Shift+F, edit_find_next F3, edit_find_prev Shift+F3).
    // Needs a find bar; TerminalView has find() and clearSearch().
    KwiAction {
        shortcuts: actions.shortcuts
        name: "clear-history"
        text: KI18n.i18nc("@action", "Clear Scrollback")
        icon.name: "edit-clear-history"
        onTriggered: actions.terminal?.session?.clearScrollback()
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "clear-history-and-reset"
        text: KI18n.i18nc("@action", "Reset Terminal")
        icon.name: "edit-clear-history"
        defaultKeys: ["Ctrl+Shift+K"]
        onTriggered: actions.terminal?.session?.resetTerminal()
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "view_zoom_in"
        text: KI18n.i18nc("@action", "Zoom In")
        icon.name: "zoom-in"
        defaultKeys: ["Ctrl++", "Ctrl+="]
        onTriggered: actions.terminal?.view?.zoomIn()
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "view_zoom_out"
        text: KI18n.i18nc("@action", "Zoom Out")
        icon.name: "zoom-out"
        defaultKeys: ["Ctrl+-"]
        onTriggered: actions.terminal?.view?.zoomOut()
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "zoom_reset"
        text: KI18n.i18nc("@action", "Reset Zoom")
        icon.name: "zoom-original"
        defaultKeys: ["Ctrl+0"]
        onTriggered: actions.terminal?.view?.resetZoom()
    }
    KwiAction {
        id: newTabAction
        shortcuts: actions.shortcuts
        name: "new-tab"
        text: KI18n.i18nc("@action", "New Tab")
        icon.name: "tab-new"
        // Kwi leaves this one to the host.
        defaultKeys: ["Ctrl+Shift+T"]
        onTriggered: actions.newTabRequested()
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "next-tab"
        text: KI18n.i18nc("@action", "Next Tab")
        icon.name: "go-next"
        defaultKeys: ["Shift+Right", "Ctrl+PgDown"]
        onTriggered: actions.switchTabRequested(1)
    }
    KwiAction {
        shortcuts: actions.shortcuts
        name: "previous-tab"
        text: KI18n.i18nc("@action", "Previous Tab")
        icon.name: "go-previous"
        defaultKeys: ["Shift+Left", "Ctrl+PgUp"]
        onTriggered: actions.switchTabRequested(-1)
    }
    KwiAction {
        id: closeTabAction
        shortcuts: actions.shortcuts
        name: "close-session"
        text: KI18n.i18nc("@action", "Close Tab")
        icon.name: "tab-close"
        defaultKeys: ["Ctrl+Shift+W"]
        onTriggered: actions.terminal?.session?.close()
    }
}
