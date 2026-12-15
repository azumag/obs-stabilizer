# --- nlohmann/json Dependency (for PresetManager) ---
# nlohmann/json is a hard build requirement, not an optional feature:
# src/core/preset_manager.cpp includes <nlohmann/json.hpp> unconditionally and
# is compiled into every target (the plugin module, BUILD_STANDALONE builds
# and stabilizer_tests). A missing header must therefore stop configure here
# with install instructions. This branch used to print only a WARNING, so
# configure succeeded and the build failed later in the compiler with
# "nlohmann/json.hpp: No such file or directory" (#382).
#
# The discovery lives in its own module, like cmake/OBSDependencies.cmake, so
# tests/test_nlohmann_json_dependency.cmake can run this exact logic against
# an empty find root, independent of the packages installed on a CI runner.
find_path(NLOHMANN_JSON_INCLUDE_DIR nlohmann/json.hpp
    PATHS
        /opt/homebrew/include  # macOS Homebrew (Apple Silicon)
        /usr/local/include      # macOS Homebrew (Intel)
        /usr/include           # Linux system
        C:/vcpkg/installed/x64-windows/include  # Windows vcpkg
        $ENV{VCPKG_ROOT}/installed/x64-windows/include  # Windows vcpkg (environment variable)
        ${CMAKE_SOURCE_DIR}/include
)

if(NOT NLOHMANN_JSON_INCLUDE_DIR)
    # find_path keeps a NOTFOUND result in the cache but searches again on the
    # next configure, so installing the package and re-running CMake is enough.
    # A preset NLOHMANN_JSON_INCLUDE_DIR skips the search, which covers
    # installs outside the paths above.
    message(FATAL_ERROR
        "nlohmann/json is required: src/core/preset_manager.cpp includes "
        "<nlohmann/json.hpp> in every build, but the header was not found. "
        "Install it, then re-run CMake:\n"
        "  Debian/Ubuntu:    sudo apt install nlohmann-json3-dev\n"
        "  macOS (Homebrew): brew install nlohmann-json\n"
        "  Windows (vcpkg):  vcpkg install nlohmann-json:x64-windows\n"
        "If it is installed elsewhere, pass "
        "-DNLOHMANN_JSON_INCLUDE_DIR=<directory containing nlohmann/json.hpp>.")
endif()

include_directories(SYSTEM ${NLOHMANN_JSON_INCLUDE_DIR})
message(STATUS "Found nlohmann/json: ${NLOHMANN_JSON_INCLUDE_DIR}")
