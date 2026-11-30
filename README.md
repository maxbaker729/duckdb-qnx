# DuckDB on QNX 8.0

DuckDB (the in-process analytics database) built and run on QNX SDP 8.0.
DuckDB has no QNX support upstream; this repository holds the build files
and the patches it needs.

Status: **builds and runs on QNX 8.0** (2026-11-29). Thirteen fixes in eight patch files. DuckDB's own test suite on QNX: **8,621 of 8,661 test cases pass (99.5%)**; the 40 failures are listed and grouped in [`results/unittest-qnx.md`](results/unittest-qnx.md).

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
| 4 | everywhere | `strdup`, `realpath`, `usleep`, `read`, `close`, `lstat` "not declared": QNX hides POSIX functions in strict C/C++ modes | `0001`: define `_QNX_SOURCE` for QNX builds |
| 5 | `helper.hpp` and file system | `stat`/`lstat` mismatches: DuckDB sets `DUCKDB_POSIX` only when `__unix__` is defined, and QNX's GCC does not define it | `0003`: QNX counts as POSIX |
| 6 | bundled libraries | concurrentqueue's semaphore (`m_sema` not declared), mbedtls's Unix detection, fast_float's `endian.h` (QNX has none) | `0004`: QNX counts as Unix-like; skip `endian.h` (GCC gives `__BYTE_ORDER__`) |
| 7 | `duckdb.h` | `conflicting declaration 'typedef uint32_t sel_t'`: QNX's `<sys/types.h>` declares an unused `sel_t` (unsigned short) under `_QNX_SOURCE` | `0005` + `0001`: set `_SEL_T_DEFINED` so QNX skips its copy. Programs using the C API on QNX include `duckdb.h` before system headers, or define `_SEL_T_DEFINED`. |
| 8 | build | `duckdb_platform_binary: not found`: the build runs a freshly built program to learn its platform, and a QNX program cannot run on the Linux build host | build flag `-DDUCKDB_EXPLICIT_PLATFORM=qnx_arm64` (DuckDB's own message suggests it). No DuckDB change. |
| 9 | `block_allocator.cpp` | `madvise` and `MADV_DONTNEED` not declared: QNX has no `madvise()` | `0006`: use POSIX `posix_madvise()` on QNX, advisory only |
| 13 | `file_system.cpp` (found by the memory-limit tests) | No error, but DuckDB's memory limit was 1638 PiB on QNX: `sysconf(_SC_PHYS_PAGES)` returns -1 there, and -1 times the page size wrapped around. On a car computer, DuckDB would never limit its own memory | `0008`: on QNX, add up the `ram` entries of the system page (`SYSPAGE_ENTRY(asinfo)`); the limit is now 80% of real memory (2.3 GiB of 3 GiB) |
| 12 | `block_allocator.cpp` (found by `test/sql/settings/block_allocator_memory.test`) | No error, but DuckDB's block allocator silently switched itself off: it reserves a large range of address space with `mmap`, and QNX backs anonymous mappings with memory at once, so the reservation failed | `0006`: add `MAP_LAZY` on QNX, so the reservation behaves as on Linux. **Not enough yet:** the test still fails because the block allocator still does not switch on (see `results/unittest-qnx.md`); still open |
| 10 | tests | `termcolor.hpp`: `#error unsupported platform`; `test_remote_optimizer.cpp`: `bzero` not declared (QNX follows POSIX 2008, which removed it) | `0007`: QNX takes termcolor's Unix branch; `memset` instead of `bzero` |
| 11 | link | `undefined reference to 'socket'`, `send`, `setsockopt` (DuckDB's built-in HTTP client): QNX keeps the BSD socket functions in a separate `libsocket` | `0001`: link `socket` on QNX, as DuckDB already adds `ws2_32` on Windows |

## Results on QNX (QEMU aarch64le guest, 2026-11-29)

**The CLI.** `./run-qnx.sh './duckdb -c "select 42; create table t as select
range i from range(1000000); select sum(i) from t; select version(); pragma platform;"'`

| query | result on QNX |
|---|---|
| `select 42` | 42 |
| `sum(i)` over a million rows | 499999500000 (correct) |
| `version()` | v2.0.1-0-g8d78114e |
| `pragma platform` | qnx_arm64 |

**The C API.** `examples/capi.c` opens a database file, creates a table,
inserts, runs a `GROUP BY` and closes:

```
cycle 1: average 4.05 V
cycle 2: average 3.90 V
```

**DuckDB's own tests.** `unittest --test-dir` with DuckDB's `test/` and
`data/` copied to the guest: **8,621 of 8,661 test cases pass (99.5%)**,
6,091,980 of 6,092,020 assertions. Every failure, grouped by cause, is in
[`results/unittest-qnx.md`](results/unittest-qnx.md).

**Memory size.** `select current_setting('memory_limit')` → 2.3 GiB on a
3 GiB guest (patch 0008; it was 1638 PiB before).

## Running it

```bash
./build-qnx.sh 4                 # in the qnx-duckdb container
./run-qnx.sh push                # strip and copy duckdb, unittest, libduckdb.so to /tmp/duck
./run-qnx.sh './duckdb -c "select 42"'
```

The guest needs room: the stock image's 60 MB data partition and 3,000
inodes are too small. The QEMU image used here was built with a 1 GB data
partition and 100,000 inodes (`mkqnximage --data-size=1024
--data-inodes=100000`).

## How it was made

Ported by Max Baker for the QNX Global Hackathon (December 2026), with help
from an AI coding assistant (Claude Code); every patch reviewed by Max.

## Licence

MIT, matching DuckDB. DuckDB itself is © DuckDB Foundation, MIT.
