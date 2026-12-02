cmake_minimum_required(VERSION 3.20)
project(moab_consumer LANGUAGES C CXX)

find_package(MOAB REQUIRED)
message(STATUS "MOAB_INCLUDE_DIRS: ${MOAB_INCLUDE_DIRS}")
message(STATUS "MOAB_LIBRARIES: ${MOAB_LIBRARIES}")

# the variables, as an autotools-built MOABConfig.cmake provides them
add_executable(hello_vars hello.cpp)
target_include_directories(hello_vars PRIVATE ${MOAB_INCLUDE_DIRS})
target_link_libraries(hello_vars PRIVATE ${MOAB_LIBRARIES})

# the imported target
add_executable(hello_target hello.cpp)
target_link_libraries(hello_target PRIVATE MOAB::MOAB)
