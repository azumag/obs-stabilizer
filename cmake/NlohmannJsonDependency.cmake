# --- nlohmann/json Dependency (for PresetManager) ---
find_path(NLOHMANN_JSON_INCLUDE_DIR nlohmann/json.hpp
    PATHS
        /opt/homebrew/include  # macOS Homebrew (Apple Silicon)
        /usr/local/include      # macOS Homebrew (Intel)
        /usr/include           # Linux system
        C:/vcpkg/installed/x64-windows/include  # Windows vcpkg
        $ENV{VCPKG_ROOT}/installed/x64-windows/include  # Windows vcpkg (environment variable)
        ${CMAKE_SOURCE_DIR}/include
)

if(NLOHMANN_JSON_INCLUDE_DIR)
    include_directories(SYSTEM ${NLOHMANN_JSON_INCLUDE_DIR})
    message(STATUS "Found nlohmann/json: ${NLOHMANN_JSON_INCLUDE_DIR}")
else()
    message(WARNING "nlohmann/json not found, PresetManager will not work in standalone mode")
endif()
