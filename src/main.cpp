#include <QFile>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQuickWindow>

#include <KAboutData>
#include <KDBusService>
#include <KLocalizedQmlContext>
#include <KLocalizedString>

#include "kwisettings.h"
#include "toggle.h"
#include "windowshadow.h"

using namespace Qt::StringLiterals;

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    KLocalizedString::setApplicationDomain("kwiake");

    KAboutData about(QStringLiteral("kwiake"), i18n("Kwiake"), QStringLiteral("0.1.0"), i18n("A Kirigami window with a Kwi terminal"), KAboutLicense::GPL_V3);
    KAboutData::setApplicationData(about);
    // A second launch exits here and signals activateRequested in the running one.
    KDBusService service(KDBusService::Unique);

    if (qEnvironmentVariableIsEmpty("QT_QUICK_CONTROLS_STYLE")) {
        QQuickStyle::setStyle(QStringLiteral("org.kde.desktop"));
    }

    // Translucent terminal backgrounds (Kwi's BackgroundOpacity) need an alpha channel.
    QQuickWindow::setDefaultAlphaBuffer(true);

    QQmlApplicationEngine engine;
    KLocalization::setupLocalizedContext(&engine);
    // Plasma runs XDG autostart entries as app-<id>@autostart.service; start those hidden until F12.
    QFile cgroup(u"/proc/self/cgroup"_s);
    const bool autostarted = cgroup.open(QIODevice::ReadOnly) && cgroup.readAll().contains("@autostart.service");
    engine.setInitialProperties({{u"kwi"_s, kwiSettings()}, {u"visible"_s, !autostarted}});
    engine.loadFromModule("org.kde.kwiake", "Main");
    if (engine.rootObjects().isEmpty()) {
        return -1;
    }
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());

    watchKwiSettings(window);
    addThemeShadow(window);
    setupToggle(window, &service);

    return app.exec();
}
