#include "toggle.h"

#include <QAction>
#include <QWindow>

#include <KDBusService>
#include <KGlobalAccel>
#include <KLocalizedString>
#include <KWindowEffects>
#include <KWindowSystem>

void setupToggle(QWindow *window, KDBusService *service)
{
    // Like Yakuake: KWin's slide effect animates show/hide from the top edge.
    KWindowEffects::slideWindow(window, KWindowEffects::TopEdge);

    auto *toggle = new QAction(QIcon::fromTheme(QStringLiteral("kwi")), i18nc("@action", "Open/Retract Kwiake"), window);
    toggle->setObjectName(QStringLiteral("toggle-window-state"));
    KGlobalAccel::self()->setGlobalShortcut(toggle, QKeySequence(Qt::Key_F12));
    QObject::connect(toggle, &QAction::triggered, window, [window, toggle] {
        if (window->isVisible() && window->isActive()) {
            window->hide();
        } else {
            // On Wayland, KWin only lets another app's focus be taken with the shortcut's XDG activation token.
            const auto tokenKey = "org.kde.kglobalaccel.activationToken";
            if (const QString token = toggle->property(tokenKey).toString(); !token.isEmpty()) {
                KWindowSystem::setCurrentXdgActivationToken(token);
                toggle->setProperty(tokenKey, QVariant());
            }
            window->show();
            window->raise();
            KWindowSystem::activateWindow(window);
        }
    });
    QObject::connect(service, &KDBusService::activateRequested, toggle, [window, toggle] {
        KWindowSystem::updateStartupId(window); // the new launch's activation token
        toggle->trigger();
    });
}
