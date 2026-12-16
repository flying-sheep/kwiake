import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

pragma ComponentBehavior: Bound

// A copy of `source` painting only its current tab, opaque: a Cutout hole for that tab.
// A translucent tab's own alpha can't tell its edges from its body.
// Give it the same geometry as `source`.
QQC2.TabBar {
    id: shape

    required property QQC2.TabBar source
    // The source's Repeater model, if any: then closing a tab doesn't rebuild every tab (and briefly empty the bar).
    property var model: source.count

    // A Cutout hides it, but that only stops painting: keep clicks, mnemonics and screen readers on the real tabs.
    enabled: false
    Accessible.ignored: true

    position: source.position
    contentHeight: source.contentHeight
    leftPadding: source.leftPadding
    rightPadding: source.rightPadding
    contentItem.visible: source.contentItem.visible
    // The style shapes a tab by its neighbors too.
    currentIndex: source.currentIndex
    // Same scroll position. Relative to each list's origin: removing tabs shifts the source's origin, not its tabs.
    Binding {
        readonly property ListView from: shape.source.contentItem as ListView
        readonly property ListView to: shape.contentItem as ListView
        target: to
        property: "contentX"
        value: from && to ? to.originX + from.contentX - from.originX : 0
    }

    Repeater {
        model: shape.model

        QQC2.TabButton {
            required property int index
            // contentChildren, unlike itemAt(), notifies when the source's tabs come and go.
            width: shape.source.contentChildren[index]?.width ?? 0
            // Nothing can click it, so a binding is safe; it also avoids TabBar missing a removed current tab.
            checked: index === shape.source.currentIndex
            opacity: checked ? 1 : 0
            Kirigami.Theme.inherit: false
            Kirigami.Theme.backgroundColor: "black"
            Kirigami.Theme.textColor: "black"
        }
    }
}
