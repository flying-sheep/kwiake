cmake_minimum_required(VERSION 3.20)
project(kwiake VERSION 0.1.0 LANGUAGES CXX)

set(QT_MIN_VERSION 6.8)
set(KF_MIN_VERSION 6.10)
# Write .qmlls.ini (build-dir import paths) next to the QML sources, for qmlls
set(QT_QML_GENERATE_QMLLS_INI ON)

find_package(ECM ${KF_MIN_VERSION} REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(ECMQmlModule)
include(ECMFindQmlModule)
include(FeatureSummary)

find_package(Qt6 ${QT_MIN_VERSION} REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2)
find_package(KF6 ${KF_MIN_VERSION} REQUIRED COMPONENTS Config CoreAddons DBusAddons GlobalAccel I18n Kirigami Svg WindowSystem)

ecm_find_qmlmodule(org.kde.kwi.terminal 1.0)
ecm_find_qmlmodule(org.kde.layershell 1.0)

add_subdirectory(src)

feature_summary(WHAT ALL FATAL_ON_MISSING_REQUIRED_PACKAGES)
