cmake_minimum_required(VERSION 3.16)
# Regression test for #382. src/core/preset_manager.cpp includes
# <nlohmann/json.hpp> in every build, so a missing header must stop CMake at
# configure time with install instructions, instead of letting configure
# succeed and the compiler fail later with "No such file or directory".
#
# Like tests/test_obs_dependency.cmake, this runs the production discovery
# module in a generated mini-project whose include search is confined to a
# chosen find root (CMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY). The result
# therefore does not depend on whether the runner already has nlohmann-json
# installed, and no compiler, OpenCV or network access is needed.
get_filename_component(repo "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
set(root "${repo}/tmp/nlohmann-json-dependency-test")
file(REMOVE_RECURSE "${root}")
file(MAKE_DIRECTORY "${root}/source" "${root}/empty" "${root}/present/usr/include/nlohmann")
# Discovery only checks that the header exists, so an empty stub is enough.
file(WRITE "${root}/present/usr/include/nlohmann/json.hpp" "// stub for the discovery test\n")
file(WRITE "${root}/source/CMakeLists.txt" "cmake_minimum_required(VERSION 3.16)\nproject(json_contract NONE)\ninclude(\"${repo}/cmake/NlohmannJsonDependency.cmake\")\n")

# Both cases run against the same module and differ only in whether the
# header exists, so the test can pass neither by always failing nor by always
# succeeding.

# Header missing: configure must fail closed and say what to install.
execute_process(COMMAND "${CMAKE_COMMAND}" -S "${root}/source" -B "${root}/build-missing"
    "-DCMAKE_FIND_ROOT_PATH=${root}/empty" -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY
    RESULT_VARIABLE result OUTPUT_VARIABLE output ERROR_VARIABLE error)
string(FIND "${output}${error}" "nlohmann/json is required" missing_message)
if(result EQUAL 0 OR missing_message EQUAL -1)
    message(FATAL_ERROR "Missing nlohmann/json did not fail at configure time:\n${output}${error}")
endif()
set(missing_output "${output}${error}")

# Header present: the same module must configure successfully and use it.
execute_process(COMMAND "${CMAKE_COMMAND}" -S "${root}/source" -B "${root}/build-present"
    "-DCMAKE_FIND_ROOT_PATH=${root}/present" -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY
    RESULT_VARIABLE result OUTPUT_VARIABLE output ERROR_VARIABLE error)
if(NOT result EQUAL 0 OR NOT "${output}" MATCHES "Found nlohmann/json: [^\n]*/present/usr/include")
    message(FATAL_ERROR "nlohmann/json in the find root was not used:\n${output}${error}")
endif()

file(REMOVE_RECURSE "${root}")
# Echo the captured error so CI logs show the exact message users get.
message(STATUS "Configure output without nlohmann/json:\n${missing_output}")
message(STATUS "nlohmann/json dependency regression passed: configure fails without the header and succeeds with it")
