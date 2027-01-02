cmake_minimum_required(VERSION 3.24)

project(AuroraHub VERSION 1.2.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_AUTOMOC ON)

# Qt 6.7+ — Qt Quick, Qt Quick Controls 2 (Basic style), Qt Quick Effects.
#
# MultiEffect (import QtQuick.Effects) ships inside qtdeclarative as a QML module and
# has no separate public CMake component in Qt 6.7–6.8; linking Qt6::Quick provides it
# at runtime, and windeployqt deploys the QtQuick/Effects module. ShaderTools is only
# needed at build time to bake qml/shaders/*.frag into .qsb.
find_package(Qt6 6.7 REQUIRED COMPONENTS
    Core
    Gui
    Network
    Qml
    Quick
    QuickControls2
    ShaderTools
)

qt_standard_project_setup(REQUIRES 6.7)

set(AURORA_QML_FILES
    qml/Main.qml
    qml/Installer.qml
    qml/Theme.qml
    qml/IconData.js
    qml/MacroData.js
    qml/KeybindsData.js
    qml/KeyLayout.js
    qml/CaptureOverlay.qml
    qml/Glyph.qml
    qml/Backdrop.qml
    qml/GlassPanel.qml
    qml/ToggleSwitch.qml
    qml/PillButton.qml
    qml/TopBar.qml
    qml/BrandMenu.qml
    qml/MacroRow.qml
    qml/MacroListPage.qml
    qml/AimRadar.qml
    qml/AimPage.qml
    qml/KeysPage.qml
    qml/OverviewBoard.qml
    qml/BackgroundPreview.qml
    qml/ColorPicker.qml
    qml/TuneSlider.qml
    qml/MiniSlider.qml
    qml/TuneSheet.qml
    qml/SettingsSheet.qml
    qml/Toast.qml
    qml/UpdateBanner.qml
)

# Theme is a QML singleton (pragma Singleton).
set_source_files_properties(qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_executable(aurora_hub
    WIN32
    MANUAL_FINALIZATION
    src/main.cpp
    src/appcontroller.h
    src/appcontroller.cpp
    src/installercontroller.h
    src/installercontroller.cpp
    src/macroengine.h
    src/macroengine.cpp
    src/macros_selftest.h
    src/macros_selftest.cpp
    src/updater.h
    src/updater.cpp
    src/win32window.h
    src/win32window.cpp
)

# Compile the background and glass shaders into runtime .qsb resources:
# qrc:/shaders/aurora.frag.qsb and qrc:/shaders/glass.frag.qsb
qt_add_shaders(aurora_hub "aurora_shaders"
    PREFIX "/shaders"
    BASE "qml/shaders"
    FILES
        qml/shaders/aurora.frag
        qml/shaders/glass.frag
)

qt_add_qml_module(aurora_hub
    URI AuroraHub
    VERSION 1.0
    QML_FILES ${AURORA_QML_FILES}
)

# Bundled fonts and app icon: qrc:/assets/...
qt_add_resources(aurora_hub "aurora_assets"
    PREFIX "/"
    BASE "."
    FILES
        assets/fonts/Inter-Regular.ttf
        assets/fonts/Inter-Medium.ttf
        assets/fonts/Inter-SemiBold.ttf
        assets/fonts/Inter-Bold.ttf
        assets/icons/app-256.png
        assets/icons/app-64.png
        assets/icons/app-32.png
        assets/icons/app.ico
)

target_compile_definitions(aurora_hub PRIVATE
    QT_NO_CAST_FROM_ASCII
    QT_NO_CAST_TO_ASCII
    AURORA_HUB_VERSION="${PROJECT_VERSION}"
)

# MSVC: treat source as UTF-8 and keep the language standard strict.
target_compile_options(aurora_hub PRIVATE
    $<$<CXX_COMPILER_ID:MSVC>:/utf-8 /permissive- /W3>
)

target_link_libraries(aurora_hub PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Network
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
)

if(WIN32)
    # Raw Win32 interop: window chrome, rounded region, DWM attributes, shortcuts.
    target_link_libraries(aurora_hub PRIVATE user32 gdi32 dwmapi ole32 shell32 advapi32)

    # Executable icon (Explorer, taskbar, Alt+Tab) from assets/icons/app.ico.
    file(TO_NATIVE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/assets/icons/app.ico" AURORA_ICON_NATIVE)
    configure_file("${CMAKE_CURRENT_SOURCE_DIR}/app.rc.in" "${CMAKE_CURRENT_BINARY_DIR}/app.rc" @ONLY)
    target_sources(aurora_hub PRIVATE "${CMAKE_CURRENT_BINARY_DIR}/app.rc")

    # Tiny self-extracting setup stub (no Qt). scripts/make-setup.ps1 appends the
    # payload zip + footer to it to produce dist/AuroraHub-Setup.exe.
    add_executable(aurora_setup_stub WIN32
        src/setup/stub.cpp
        "${CMAKE_CURRENT_BINARY_DIR}/app.rc"
    )
    target_compile_options(aurora_setup_stub PRIVATE
        $<$<CXX_COMPILER_ID:MSVC>:/utf-8 /permissive- /W3>
    )
    target_compile_definitions(aurora_setup_stub PRIVATE UNICODE _UNICODE)
endif()

qt_finalize_executable(aurora_hub)
