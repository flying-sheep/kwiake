import QtQuick
import QtQuick.Effects

pragma ComponentBehavior: Bound

// Shows its children except where `hole` paints, e.g. a background that leaves room for a translucent item.
// The hole only needs to paint the cut-out shape (opaque, edges antialiased); it isn't shown itself.
Item {
    id: cutout

    // Stretched over this item, so give it the same geometry.
    required property Item hole

    ShaderEffectSource {
        id: mask
        sourceItem: cutout.hole
        hideSource: true
        visible: false
    }

    layer.enabled: true
    layer.effect: MultiEffect {
        maskEnabled: true
        maskInverted: true
        maskSource: mask
        // Soft edge, ramping over the whole alpha range (from min·(1+spread)−spread to min·(1+spread)),
        // so edge pixels keep the part of the children the hole doesn't cover.
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
}
