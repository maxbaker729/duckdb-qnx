# DuckDB on QNX 8.0

DuckDB (the in-process analytics database) built and run on QNX SDP 8.0.
DuckDB has no QNX support upstream; this repository holds the build files
and the patches it needs.

Status: **work in progress** (spike started 2026-11-29).

## Versions

| Piece | Version |
|---|---|
| DuckDB | v2.0.1 (commit 8d78114e), pinned |
| QNX | SDP 8.0 (Build 141) |
| Target | QEMU `virt`, aarch64le |
| Toolchain | `ntoaarch64-gcc` / `ntoaarch64-g++` 12.2.0 from the SDP (see `qnx.cmake` for why not `qcc`) |
| Build host | linux/amd64 container (Ubuntu 22.04), CMake 3.22, Ninja 1.10 |

## Build

```bash
git clone --depth 1 --branch v2.0.1 https://github.com/duckdb/duckdb.git duckdb
(cd duckdb && for p in ../patches/*.patch; do git apply "$p"; done)
./build-qnx.sh 6        # configure + build inside the qnx-duckdb container
```

Extensions built in: core_functions, parquet, json, icu (DuckDB's defaults).

## What broke

| # | Where | Error | Fix |
|---|---|---|---|
| 1 | CMake configure | `EXTENSION static build is only intended for Linux and Windows on MVSC`: CMake identifies `qcc` as compiler "QCC", and DuckDB's CMake checks for "GNU" or "Clang" | Toolchain uses QNX's plain GCC drivers (`ntoaarch64-g++`), which CMake identifies as GNU. No DuckDB change. |
| 2 | CMake / jemalloc | `sys/syscall.h: No such file or directory` in jemalloc: DuckDB names every Unix "linux" and turns its jemalloc allocator on; jemalloc needs Linux system calls | `0001`: name the OS "qnx" when `CMAKE_SYSTEM_NAME` is QNX, so jemalloc stays off and QNX's own allocator is used |
| 3 | `platform.hpp` | `features.h: No such file or directory`: a glibc header, used to tell glibc from musl | `0002`: skip it on `__QNX__` (as on FreeBSD and macOS) and report the platform as `qnx_arm64` |

## Results on QNX

To come: the CLI check, the C API check, and DuckDB's fast unit tests.

## Licence

MIT, matching DuckDB. DuckDB itself is © DuckDB Foundation, MIT.
