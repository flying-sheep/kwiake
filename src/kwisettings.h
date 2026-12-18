#pragma once

#include <QVariantMap>

class QWindow;

// Kwi's own settings (schema: TerminalPreferences.kcfg), read from kwiterminalrc.
QVariantMap kwiSettings();

// Apply background blur from the window's `kwi` property, and replace that property
// (and the blur) whenever kwiterminalrc changes.
void watchKwiSettings(QWindow *window);
