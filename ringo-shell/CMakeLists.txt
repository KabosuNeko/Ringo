cmake_minimum_required(VERSION 3.16)
project(IslandBackend VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui DBus Qml Network)

enable_testing()

qt_add_qml_module(IslandBackend
    URI IslandBackend
    VERSION 1.0
    PLUGIN_TARGET IslandBackendPlugin
    SOURCES
        backend/WifiController.h
        backend/WifiController.cpp
        backend/WifiNetworkModel.h
        backend/WifiNetworkModel.cpp
        backend/BluetoothPairingAgent.h
        backend/BluetoothPairingAgent.cpp
        backend/BluetoothController.h
        backend/BluetoothController.cpp
        backend/BluetoothDeviceModel.h
        backend/BluetoothDeviceModel.cpp
        backend/LockController.h
        backend/LockController.cpp
        backend/PamConversation.h
        backend/PamConversation.cpp
        backend/SystemMonitor.h
        backend/SystemMonitor.cpp
        backend/WeatherController.h
        backend/WeatherController.cpp
        backend/BrightnessController.h
        backend/BrightnessController.cpp
        backend/NiriController.h
        backend/NiriController.cpp
        backend/FuzzySearch.h
        backend/FuzzySearch.cpp
        backend/CliphistModel.h
        backend/CliphistModel.cpp
        backend/NightLightController.h
        backend/NightLightController.cpp
        backend/Notifier.h
        backend/Notifier.cpp
        backend/StateStore.h
        backend/StateStore.cpp
        backend/Tools.h
        backend/Tools.cpp
)

target_compile_definitions(IslandBackend PRIVATE RINGO_VERSION="${PROJECT_VERSION}")

target_include_directories(IslandBackend PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/backend)

target_link_libraries(IslandBackend PRIVATE Qt6::Core Qt6::Gui Qt6::DBus Qt6::Qml Qt6::Network pam)

set_target_properties(IslandBackend IslandBackendPlugin PROPERTIES
    BUILD_WITH_INSTALL_RPATH TRUE
    INSTALL_RPATH "$ORIGIN"
)

add_custom_command(TARGET IslandBackendPlugin POST_BUILD
    COMMAND sed -i "/^prefer/d" ${CMAKE_CURRENT_BINARY_DIR}/qmldir
    COMMENT "Stripping prefer line from generated qmldir"
)

# Pure model regression: duplicate BlueZ paths and row removal.
add_executable(test_bluetooth_model
    tests/test_bluetooth_model.cpp
    backend/BluetoothDeviceModel.cpp
)
target_include_directories(test_bluetooth_model PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/backend)
target_link_libraries(test_bluetooth_model PRIVATE Qt6::Core)
add_test(NAME bluetooth_model COMMAND test_bluetooth_model)

add_executable(test_wifi_keymgmt
    tests/test_wifi_keymgmt.cpp
    backend/WifiNetworkModel.cpp
)
target_include_directories(test_wifi_keymgmt PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/backend)
target_link_libraries(test_wifi_keymgmt PRIVATE Qt6::Core)
add_test(NAME wifi_keymgmt COMMAND test_wifi_keymgmt)

add_executable(test_fuzzy_search
    tests/test_fuzzy_search.cpp
    backend/FuzzySearch.cpp
)
target_include_directories(test_fuzzy_search PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/backend)
target_link_libraries(test_fuzzy_search PRIVATE Qt6::Core Qt6::Qml)
add_test(NAME fuzzy_search COMMAND test_fuzzy_search)

add_executable(test_pam_conversation
    tests/test_pam_conversation.cpp
    backend/PamConversation.cpp
)
target_include_directories(test_pam_conversation PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/backend)
target_link_libraries(test_pam_conversation PRIVATE Qt6::Core)
add_test(NAME pam_conversation COMMAND test_pam_conversation)

# The C++ tests check with assert(); a Release build defines NDEBUG and would
# compile every check away, so the tests always passed.
foreach(t test_bluetooth_model test_wifi_keymgmt test_fuzzy_search test_pam_conversation)
    target_compile_options(${t} PRIVATE -UNDEBUG)
endforeach()

# The config loader needs qs (no compositor: QT_QPA_PLATFORM=offscreen works).
# Optional here; CI runs it in its own Arch job.
find_program(QS_EXECUTABLE qs)
if(QS_EXECUTABLE)
    add_test(NAME config_jsonc
        COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/../scripts/test-config-jsonc.sh ${QS_EXECUTABLE})
    add_test(NAME shell_js
        COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/../scripts/test-shell-js.sh ${QS_EXECUTABLE})
endif()
