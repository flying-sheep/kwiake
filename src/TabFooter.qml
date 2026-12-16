import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.ki18n
import org.kde.kirigami as Kirigami
import org.kde.kwi.terminal as Kwi

pragma ComponentBehavior: Bound

// Tabs and window controls at the bottom like Yakuake; the bar doubles as the window's bottom frame.
// The TabBar spans the full width so its background attaches the tabs to the page;
// the controls sit on top of it, in its side padding.
Item {
    id: footer

    required property ListModel model
    // The current tab continues this terminal view.
    required property Kwi.TerminalView currentView
    required property bool autoHide
    required property QQC2.Action addTabAction

    property alias currentIndex: tabBar.currentIndex
    readonly property QQC2.TabButton currentTab: tabBar.currentItem as QQC2.TabButton

    implicitHeight: Math.max(tabBar.implicitHeight, leftControls.implicitHeight, rightControls.implicitHeight)

    QQC2.TabBar {
        id: tabBar
        anchors.fill: parent
        position: QQC2.TabBar.Footer
        leftPadding: leftControls.width
        rightPadding: rightControls.width
        // Hiding only the tabs keeps the window controls reachable.
        contentItem.visible: !footer.autoHide || count > 1

        Repeater {
            model: footer.model
            Tab {}
        }
    }

    component Tab: QQC2.TabButton {
        required property string title
        text: title || KI18n.i18nc("@title:tab", "Shell")

        // Removing the current tab keeps currentIndex, so TabBar never checks the tab moving into its place.
        readonly property bool current: QQC2.TabBar.index === QQC2.TabBar.tabBar?.currentIndex
        onCurrentChanged: if (current) checked = true

        // The current tab continues its terminal: same colors and translucency.
        // The style paints tabs from Kirigami.Theme, so recolor that and keep the native look.
        // Custom colors only reach the style item with inherit off.
        readonly property Kwi.TerminalView view: checked ? footer.currentView : null
        Kirigami.Theme.inherit: view === null
        Kirigami.Theme.backgroundColor: view ? Qt.alpha(view.backgroundColor, view.backgroundOpacity) : "transparent"
        Kirigami.Theme.textColor: view?.foregroundColor ?? "transparent"
    }

    // The hole in the bar's fill and top line, where the current tab continues its terminal.
    TabBarShape {
        id: shapeBar
        anchors.fill: parent
        source: tabBar
        model: footer.model
    }

    // Otherwise the bar is see-through, and the controls get unreadable over a window of contrasting color.
    Cutout {
        anchors.fill: parent
        z: -1
        hole: shapeBar
        Rectangle {
            anchors.fill: parent
            color: Kirigami.Theme.backgroundColor
        }
    }
    Cutout {
        anchors.fill: parent
        z: 1
        hole: shapeBar
        Kirigami.Separator {
            anchors { left: parent.left; right: parent.right; top: parent.top }
        }
    }

    // Bottom rim of the whole window
    Kirigami.Separator {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        z: 1
    }

    // Stands in for the hidden lone tab.
    QQC2.Label {
        visible: !tabBar.contentItem.visible
        anchors.centerIn: parent
        // Stay centered in the whole bar without running under either side's controls.
        width: Math.min(implicitWidth, parent.width - 2 * Math.max(leftControls.width, rightControls.width))
        elide: Text.ElideRight
        text: footer.currentTab?.text ?? ""
    }

    RowLayout {
        id: leftControls
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        spacing: 0

        QQC2.ToolButton {
            action: footer.addTabAction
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
            onClicked: footer.Window.window.hide()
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
