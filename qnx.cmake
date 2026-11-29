# CMake toolchain: QNX SDP 8.0, aarch64le, GCC 12.2.
# Uses QNX's plain GCC drivers, not qcc/q++: CMake reports qcc as "QCC",
# and DuckDB's CMake checks for "GNU" or "Clang" in 23 places. The drivers
# are the same GCC 12.2 and still define __QNX__ and __QNXNTO__.
# Needs QNX_HOST and QNX_TARGET set (source qnxsdp-env.sh first).
set(CMAKE_SYSTEM_NAME QNX)
set(CMAKE_SYSTEM_VERSION 8.0.0)
set(CMAKE_SYSTEM_PROCESSOR aarch64)

set(CMAKE_C_COMPILER ntoaarch64-gcc)
set(CMAKE_CXX_COMPILER ntoaarch64-g++)

set(CMAKE_SYSROOT $ENV{QNX_TARGET})
set(CMAKE_FIND_ROOT_PATH $ENV{QNX_TARGET} $ENV{QNX_TARGET}/aarch64le)
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
