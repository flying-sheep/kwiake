#include "windowshadow.h"

#include <QWindow>

#include <KConfigGroup>
#include <KSharedConfig>
#include <KSvg/ImageSet>
#include <KSvg/Svg>
#include <KWindowShadow>

using namespace Qt::StringLiterals;

// Layer-shell windows get no decoration, so no shadow: use the Plasma theme's dialog shadow,
// like Plasma's own popups, below the bottom edge only (the window spans the full width and touches the top).
void addThemeShadow(QWindow *window)
{
    const QString plasmaTheme = KSharedConfig::openConfig(u"plasmarc"_s)->group(u"Theme"_s).readEntry("name", u"default"_s);
    KSvg::ImageSet imageSet(plasmaTheme, u"plasma/desktoptheme"_s);
    KSvg::Svg svg;
    svg.setImageSet(&imageSet);
    svg.setImagePath(u"dialogs/background"_s);
    svg.setDevicePixelRatio(window->devicePixelRatio());

    auto tile = KWindowShadowTile::Ptr::create();
    tile->setImage(svg.pixmap(u"shadow-bottom"_s).toImage());
    const QSizeF marginHint = svg.elementSize(u"shadow-hint-bottom-margin"_s);
    const int size = marginHint.isValid() ? marginHint.height() : svg.elementSize(u"shadow-bottom"_s).height();

    auto *shadow = new KWindowShadow(window);
    shadow->setBottomTile(tile);
    shadow->setPadding(QMargins(0, 0, 0, size));
    shadow->setWindow(window);
    // KWindowShadow doesn't follow the surface, which hide() destroys.
    const auto update = [shadow](bool visible) {
        shadow->destroy();
        if (visible) {
            shadow->create();
        }
    };
    update(window->isVisible());
    QObject::connect(window, &QWindow::visibleChanged, shadow, update);
}
