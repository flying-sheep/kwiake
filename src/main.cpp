#include <QAction>
#include <QFileSystemWatcher>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QStandardPaths>

#include <KAboutData>
#include <KConfigGroup>
#include <KDBusService>
#include <KGlobalAccel>
#include <KLocalizedQmlContext>
#include <KLocalizedString>
#include <KSharedConfig>
#include <KWindowEffects>
#include <KWindowSystem>

using namespace Qt::StringLiterals;

// Kwi's own settings (schema: TerminalPreferences.kcfg). Kwi exports no settings type,
// so read the shared file; defaults mirror the kcfg.
static QVariantMap kwiSettings()
{
    const auto config = KSharedConfig::openConfig(QStringLiteral("kwiterminalrc"));
    const KConfigGroup appearance = config->group(QStringLiteral("Appearance"));
    const KConfigGroup terminal = config->group(QStringLiteral("Terminal"));
    const KConfigGroup behavior = config->group(QStringLiteral("Behavior"));

    QFont font = QFontDatabase::systemFont(QFontDatabase::FixedFont);
    if (!appearance.readEntry("UseSystemFont", true)) {
        font.setFamily(appearance.readEntry("FontFamily", font.family()));
        if (const double size = appearance.readEntry("FontPointSize", 0.0); size > 0) {
            font.setPointSizeF(size);
        }
    }
    const QString boldStyle = appearance.readEntry("BoldTextStyle", QStringLiteral("BoldFont"));

    return {
        {u"fontFamily"_s, font.family()},
        {u"fontPointSize"_s, font.pointSizeF()},
        {u"colorScheme"_s, appearance.readEntry("ColorScheme", QStringLiteral("system"))},
        {u"boldFontEnabled"_s, boldStyle != u"BrightColors"},
        {u"boldIsBright"_s, boldStyle != u"BoldFont"},
        {u"backgroundOpacity"_s, appearance.readEntry("BackgroundOpacity", 1.0)},
        {u"backgroundBlur"_s, appearance.readEntry("BackgroundBlur", false)},
        {u"autoHideTabBar"_s, appearance.readEntry("AutoHideTabBar", false)},
        {u"showScrollBar"_s, appearance.readEntry("ShowScrollBar", true)},
        {u"scrollbackLines"_s, terminal.readEntry("ScrollbackLines", -1)},
        {u"silenceSeconds"_s, terminal.readEntry("SilenceSeconds", 10)},
        {u"cursorStyle"_s, terminal.readEntry("CursorStyle", QStringLiteral("block"))},
        {u"cursorBlinking"_s, terminal.readEntry("CursorBlinking", false)},
        {u"confirmMultilinePaste"_s, behavior.readEntry("ConfirmMultilinePaste", true)},
        {u"copyOnSelect"_s, behavior.readEntry("CopyOnSelect", false)},
        {u"requireCtrlForLinks"_s, behavior.readEntry("RequireCtrlForLinks", true)},
    };
}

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
    engine.setInitialProperties({{u"kwi"_s, kwiSettings()}});
    engine.loadFromModule("org.kde.kwiake", "Main");
    if (engine.rootObjects().isEmpty()) {
        return -1;
    }
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());

    // Kwi saves without KConfig's Notify flag, so KConfigWatcher stays silent: watch the file.
    // KConfig saves by renaming a new file over it, which drops it from the watcher,
    // so watch the directory too (catches the rename, and a file created later).
    const QString configDir = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
    const QString configPath = configDir + u"/kwiterminalrc"_s;
    QFileSystemWatcher watcher({configDir});
    watcher.addPath(configPath);
    QVariantMap applied; // empty, so the first reload() applies everything
    const auto reload = [&watcher, &configPath, &applied, window] {
        if (!watcher.files().contains(configPath)) {
            watcher.addPath(configPath);
        }
        KSharedConfig::openConfig(u"kwiterminalrc"_s)->reparseConfiguration();
        QVariantMap settings = kwiSettings();
        if (settings == applied) {
            return; // some other file in the directory changed
        }
        applied = std::move(settings);
        window->setProperty("kwi", applied);
        KWindowEffects::enableBlurBehind(window, applied[u"backgroundBlur"_s].toBool());
    };
    reload();
    QObject::connect(&watcher, &QFileSystemWatcher::fileChanged, window, reload);
    QObject::connect(&watcher, &QFileSystemWatcher::directoryChanged, window, reload);
    // Like Yakuake: KWin's slide effect animates show/hide from the top edge.
    KWindowEffects::slideWindow(window, KWindowEffects::TopEdge);

    auto *toggle = new QAction(QIcon::fromTheme(QStringLiteral("kwi")), i18nc("@action", "Open/Retract Kwiake"), &app);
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
    // Like Yakuake: launching it again toggles the window.
    QObject::connect(&service, &KDBusService::activateRequested, toggle, [window, toggle] {
        KWindowSystem::updateStartupId(window); // the new launch's activation token
        toggle->trigger();
    });

    return app.exec();
}
