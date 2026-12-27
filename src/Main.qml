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

    Actions {
        id: actions
        shortcuts: root.kwi.shortcuts
        terminal: root.currentTerminal
        onNewTabRequested: root.newTab()
        onSwitchTabRequested: step => tabFooter.currentIndex = (tabFooter.currentIndex + step + tabs.count) % tabs.count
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
                        // Closing the last tab only hides the window, with a fresh tab in its place:
                        // a Session that was close()d can't be started again.
                        onExited: Qt.callLater(() => {
                            if (tabs.count === 1) {
                                root.hide();
                                root.newTab();
                            }
                            tabs.remove(terminal.index);
                        })
                    }

                    onContextMenuRequested: contextMenu.popup()

                    QQC2.Menu {
                        id: contextMenu

                        QQC2.MenuItem { action: actions.copy }
                        QQC2.MenuItem { action: actions.paste }
                        QQC2.MenuSeparator {}
                        QQC2.MenuItem { action: actions.newTab }
                        QQC2.MenuItem { action: actions.closeTab }
                    }
                }
            }
        }

        footer: TabFooter {
            id: tabFooter
            model: tabs
            currentView: root.currentTerminal?.view ?? null
            autoHide: root.kwi.autoHideTabBar
            addTabAction: actions.newTab
        }
    }
}
