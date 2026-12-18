#pragma once

class KDBusService;
class QWindow;

// Like Yakuake: F12 (a global shortcut) and launching Kwiake again show or retract the window.
void setupToggle(QWindow *window, KDBusService *service);
