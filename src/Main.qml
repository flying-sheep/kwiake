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

    // Kwi's settings from kwiterminalrc, read once at startup in main.cpp.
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
        tabBar.currentIndex = tabs.count - 1;
    }

    ListModel {
        id: tabs
        Component.onCompleted: root.newTab()
    }

    readonly property Kwi.Terminal currentTerminal: terminals.itemAt(tabBar.currentIndex) as Kwi.Terminal
    readonly property QQC2.TabButton currentTab: tabBar.currentItem as QQC2.TabButton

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
            currentIndex: tabBar.currentIndex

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
                        onExited: Qt.callLater(() => tabs.count > 1 ? tabs.remove(terminal.index) : Qt.quit())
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

        // Tabs and window controls at the bottom like Yakuake; the bar doubles as the window's bottom frame.
        // The TabBar spans the full width so its background attaches the tabs to the page;
        // the controls sit on top of it, in its side padding.
        footer: Item {
            id: footer
            implicitHeight: Math.max(tabBar.implicitHeight, leftControls.implicitHeight, rightControls.implicitHeight)

            // The current tab's extent here; tabs aren't siblings, so anchors can't reach them.
            readonly property bool tabsShown: tabBar.contentItem.visible && root.currentTab !== null
            readonly property real gapStart: tabsShown
                ? tabBar.contentItem.x + root.currentTab.x - ((tabBar.contentItem as ListView)?.contentX ?? 0)
                : width
            readonly property real gapEnd: tabsShown ? gapStart + root.currentTab.width : width

            QQC2.TabBar {
                id: tabBar
                anchors.fill: parent
                position: QQC2.TabBar.Footer
                leftPadding: leftControls.width
                rightPadding: rightControls.width
                // Hiding only the tabs keeps the window controls reachable.
                contentItem.visible: !root.kwi.autoHideTabBar || count > 1

                Repeater {
                    model: tabs

                    QQC2.TabButton {
                        id: tab
                        required property string title
                        text: title || KI18n.i18nc("@title:tab", "Shell")

                        // The current tab continues its terminal: same colors and translucency.
                        // The style paints tabs from Kirigami.Theme, so recolor that and keep the native look.
                        // Custom colors only reach the style item with inherit off.
                        readonly property Kwi.TerminalView view: checked ? root.currentTerminal?.view ?? null : null
                        Kirigami.Theme.inherit: view === null
                        Kirigami.Theme.backgroundColor: view ? Qt.alpha(view.backgroundColor, view.backgroundOpacity) : "transparent"
                        Kirigami.Theme.textColor: view?.foregroundColor ?? "transparent"
                    }
                }
            }

            // Left and right of the current tab
            Kirigami.Separator {
                anchors.top: parent.top
                width: footer.gapStart
                z: 1
            }
            Kirigami.Separator {
                anchors.top: parent.top
                x: footer.gapEnd
                width: footer.width - footer.gapEnd
                z: 1
            }

            // Bottom rim of the whole window
            Kirigami.Separator {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                z: 1
            }

            RowLayout {
                id: leftControls
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                spacing: 0

                QQC2.ToolButton {
                    action: newTabAction
                    display: QQC2.AbstractButton.IconOnly
                    QQC2.ToolTip.text: text
                    QQC2.ToolTip.visible: hovered
                }
            }

            RowLayout {
                id: rightControls
                anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                spacing: 0

                QQC2.ToolButton {
                    icon.name: "window-shade"
                    text: KI18n.i18nc("@action:button", "Retract")
                    display: QQC2.AbstractButton.IconOnly
                    QQC2.ToolTip.text: text
                    QQC2.ToolTip.visible: hovered
                    onClicked: root.hide()
                }

                QQC2.ToolButton {
                    icon.name: "window-close"
                    text: KI18n.i18nc("@action:button", "Quit")
                    display: QQC2.AbstractButton.IconOnly
                    QQC2.ToolTip.text: text
                    QQC2.ToolTip.visible: hovered
                    onClicked: Qt.quit()
                }
            }
        }
    }
}
