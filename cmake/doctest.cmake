cmake_minimum_required(VERSION 3.16...3.29)

option(ENABLE_TEST_COVERAGE "Enable test coverage" OFF)
option(TEST_INSTALLED_VERSION "Test the version found by find_package" ON)

list(REMOVE_ITEM sources "${CMAKE_CURRENT_SOURCE_DIR}/${PROJECT_NAME}/main.cc")

enable_testing()

include(${doctest_SOURCE_DIR}/scripts/cmake/doctest.cmake)

# Add a test suite compiled with a C++ standard, such as 20.
function(add_test_suite target output_name standard)
  add_executable(${target} ${sources} ${test_sources})

  target_link_libraries(${target} PRIVATE doctest::doctest fmt::fmt matchit)

  if(${PROJECT_NAME}_HEADER_ONLY)
    target_link_libraries(${target} PRIVATE ${PROJECT_NAME}::${PROJECT_NAME})
  endif()

  set_target_properties(
    ${target}
    PROPERTIES CXX_STANDARD ${standard}
               CXX_STANDARD_REQUIRED ON
               OUTPUT_NAME ${output_name})

  target_include_directories(${target} PRIVATE ${PROJECT_SOURCE_DIR})

  if(CMAKE_CXX_COMPILER_ID MATCHES "Clang" OR CMAKE_CXX_COMPILER_ID MATCHES
                                              "GNU")
    target_compile_options(
      ${target} PRIVATE -DROOT_TEST_PATH=${CMAKE_CURRENT_SOURCE_DIR} -DDEBUG
                        -Wall -Wpedantic -Wextra -Werror)
  elseif(MSVC)
    target_compile_options(${target} PRIVATE /W4 /WX)
    target_compile_definitions(${target} PRIVATE DOCTEST_CONFIG_USE_STD_HEADERS)
  endif()

  doctest_discover_tests(${target} TEST_PREFIX "cpp${standard}/")
endfunction()

add_test_suite(Test_Suite test_suite 20)

# Uncomment to also test a library with a later standard:

# add_test_suite(Test_Suite_CPP23 test_suite_cpp23 23)

if(ENABLE_TEST_COVERAGE)
  message(STATUS "Clang coverage enabled: adding -fprofile-instr-generate")
  target_compile_options(Test_Suite PUBLIC -fprofile-instr-generate
                                           -fcoverage-mapping)
  target_link_options(Test_Suite PUBLIC -fprofile-instr-generate
                      -fcoverage-mapping)

  find_program(LLVM_PROFDATA llvm-profdata)
  find_program(LLVM_COV llvm-cov)

  if(LLVM_PROFDATA AND LLVM_COV)

    add_custom_target(
      coverage
      COMMAND ./test_suite
      COMMAND ${LLVM_PROFDATA} merge -sparse default.profraw -o
              coverage.profdata
      COMMAND
        ${LLVM_COV} show ./test_suite -instr-profile=coverage.profdata
        -show-line-counts-or-regions -show-region-summary=false
        -show-branch-summary=false -output-dir=coverage_report -format=html
        ${CMAKE_SOURCE_DIR}/${PROJECT_NAME}
      WORKING_DIRECTORY ${CMAKE_BINARY_DIR}
      COMMENT "Generating Clang native coverage report...")
  endif()
endif()
