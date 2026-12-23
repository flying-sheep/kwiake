#include "kwisettings.h"

#include <QFontDatabase>
#include <QWindow>

#include <KConfigGroup>
#include <KConfigWatcher>
#include <KSharedConfig>
#include <KWindowEffects>

using namespace Qt::StringLiterals;

static const QStringList configFiles{u"kwiterminalrc"_s, u"kwirc"_s};

// Shortcuts the user changed in Kwi's own window, by Kwi's action names; KActionCollection's format.
static QVariantMap kwiShortcuts()
{
    QVariantMap shortcuts;
    const QMap<QString, QString> entries = KSharedConfig::openConfig(u"kwirc"_s)->group(u"KwiTerminalShortcuts"_s).entryMap();
    for (const auto &[name, value] : entries.asKeyValueRange()) {
        QStringList keys;
        for (const QString &key : value.split(u';')) {
            if (const QString trimmed = key.trimmed(); !trimmed.isEmpty() && trimmed != u"none") {
                keys.append(trimmed);
            }
        }
        shortcuts.insert(name, keys);
    }
    return shortcuts;
}

// Kwi exports no settings type, so read the shared files; defaults mirror the kcfg.
QVariantMap kwiSettings()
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
        {u"shortcuts"_s, kwiShortcuts()},
    };
}

static void applyBlur(QWindow *window)
{
    KWindowEffects::enableBlurBehind(window, window->property("kwi").toMap()[u"backgroundBlur"_s].toBool());
}

void watchKwiSettings(QWindow *window)
{
    applyBlur(window);

    // KConfigWatcher reparses the config before emitting.
    for (const QString &file : configFiles) {
        auto watcher = KConfigWatcher::create(KSharedConfig::openConfig(file));
        QObject::connect(watcher.data(), &KConfigWatcher::configChanged, window, [watcher, window] {
            window->setProperty("kwi", kwiSettings());
            applyBlur(window);
        });
    }
}
