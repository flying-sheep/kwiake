import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.ki18n
import org.kde.kirigami as Kirigami
import org.kde.kwi.terminal as Kwi
import org.kde.layershell as LayerShell

pragma ComponentBehavior: Bound

Kirigami.ApplicationWindow {
    id: root

    // Wayland: dock to the top edge at full width; height comes from `height`.
    // Must be set before the window is first shown.
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.layer: LayerShell.Window.LayerTop
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityOnDemand
    LayerShell.Window.scope: "kwiake"

    // Kwi's settings from kwiterminalrc, read in main.cpp and replaced when the file changes.
    required property var kwi

    height: 900
    title: root.currentTab?.text || KI18n.i18n("Kwiake")
    // Each terminal draws its own (possibly translucent) background.
    color: "transparent"

    // Closing the last tab only hides the window; showing it again restarts that tab's shell.
    onVisibleChanged: {
        const session = root.currentTerminal?.session;
        if (visible && session?.state === Kwi.Session.State.Exited) {
            session.resetTerminal();
            session.clearScrollback();
            session.start();
        }
    }

    Kirigami.PromptDialog {
        id: pasteDialog

        property Kwi.Session origin
        property string text

        title: KI18n.i18nc("@title:window", "Paste Multiple Lines?")
        subtitle: text
        standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
        onAccepted: origin?.pasteApprovedText(text)
    }

    function newTab(): void {
        tabs.append({ title: "" });
        tabFooter.currentIndex = tabs.count - 1;
    }

    ListModel {
        id: tabs
        Component.onCompleted: root.newTab()
    }

    readonly property Kwi.Terminal currentTerminal: terminals.itemAt(tabFooter.currentIndex) as Kwi.Terminal
    readonly property QQC2.TabButton currentTab: tabFooter.currentTab

    // Window-wide shortcuts; menu items and buttons reuse these, so the menu shows the key sequence.
    QQC2.Action {
        id: copyAction
        text: KI18n.i18nc("@action:inmenu", "Copy")
        icon.name: "edit-copy"
        shortcut: "Ctrl+Shift+C"
        onTriggered: root.currentTerminal?.view.copy()
    }
    QQC2.Action {
        id: pasteAction
        text: KI18n.i18nc("@action:inmenu", "Paste")
        icon.name: "edit-paste"
        shortcut: "Ctrl+Shift+V"
        onTriggered: root.currentTerminal?.view.paste()
    }
    QQC2.Action {
        id: newTabAction
        text: KI18n.i18nc("@action", "New Tab")
        icon.name: "tab-new"
        shortcut: "Ctrl+Shift+T"
        onTriggered: root.newTab()
    }
    QQC2.Action {
        id: closeTabAction
        text: KI18n.i18nc("@action", "Close Tab")
        icon.name: "tab-close"
        shortcut: "Ctrl+Shift+W"
        onTriggered: root.currentTerminal?.session.close()
    }

    pageStack.initialPage: Kirigami.Page {
        padding: 0
        globalToolBarStyle: Kirigami.ApplicationHeaderStyle.None
        background: null

        StackLayout {
            anchors.fill: parent
            currentIndex: tabFooter.currentIndex

            Repeater {
                id: terminals
                model: tabs

                Kwi.Terminal {
                    id: terminal

                    required property int index

                    focus: StackLayout.isCurrentItem
                    showScrollBar: root.kwi.showScrollBar
                    view.fontFamily: root.kwi.fontFamily
                    view.fontPointSize: root.kwi.fontPointSize
                    view.colorScheme: root.kwi.colorScheme
                    view.boldFontEnabled: root.kwi.boldFontEnabled
                    view.boldIsBright: root.kwi.boldIsBright
                    view.backgroundOpacity: root.kwi.backgroundOpacity
                    view.cursorStyle: root.kwi.cursorStyle
                    view.cursorBlinking: root.kwi.cursorBlinking
                    view.confirmMultilinePaste: root.kwi.confirmMultilinePaste
                    view.copyOnSelect: root.kwi.copyOnSelect
                    view.requireCtrlForLinks: root.kwi.requireCtrlForLinks

                    onMultilinePasteRequested: (origin, text) => {
                        pasteDialog.origin = origin;
                        pasteDialog.text = text;
                        pasteDialog.open();
                    }

                    session: Kwi.Session {
                        scrollbackLines: root.kwi.scrollbackLines
                        silenceSeconds: root.kwi.silenceSeconds
                        Component.onCompleted: start()
                        onApplicationTitleChanged: tabs.setProperty(terminal.index, "title", applicationTitle)
                        onLaunchedProgramNameChanged: {
                            if (!applicationTitle) {
                                tabs.setProperty(terminal.index, "title", launchedProgramName);
                            }
                        }
                        // Removing the delegate destroys this Session, so not from inside its own signal.
                        onExited: Qt.callLater(() => tabs.count > 1 ? tabs.remove(terminal.index) : root.hide())
                    }

                    onContextMenuRequested: contextMenu.popup()

                    QQC2.Menu {
                        id: contextMenu

                        QQC2.MenuItem { action: copyAction }
                        QQC2.MenuItem { action: pasteAction }
                        QQC2.MenuSeparator {}
                        QQC2.MenuItem { action: newTabAction }
                        QQC2.MenuItem { action: closeTabAction }
                    }
                }
            }
        }

        footer: TabFooter {
            id: tabFooter
            model: tabs
            currentView: root.currentTerminal?.view ?? null
            autoHide: root.kwi.autoHideTabBar
            addTabAction: newTabAction
        }
    }
}
