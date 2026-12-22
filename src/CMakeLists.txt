add_executable(kwiake main.cpp kwisettings.cpp toggle.cpp windowshadow.cpp)

ecm_add_qml_module(kwiake URI org.kde.kwiake GENERATE_PLUGIN_SOURCE)
ecm_target_qml_sources(kwiake SOURCES Main.qml Actions.qml KwiAction.qml TabFooter.qml TabBarShape.qml Cutout.qml)

target_link_libraries(kwiake PRIVATE
    Qt6::Quick
    Qt6::QuickControls2
    KF6::ConfigCore
    KF6::CoreAddons
    KF6::DBusAddons
    KF6::GlobalAccel
    KF6::I18n
    KF6::I18nQml
    KF6::Svg
    KF6::WindowSystem
)

install(TARGETS kwiake ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})
install(FILES org.kde.kwiake.desktop DESTINATION ${KDE_INSTALL_APPDIR})
