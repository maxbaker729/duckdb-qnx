#!/usr/bin/env bash
# Configure and build DuckDB for QNX 8.0 aarch64le, inside the qnx-duckdb container.
#   ./build-qnx.sh [jobs]     (run on the Mac; logs to build/qnx.log)
set -euo pipefail
JOBS="${1:-6}"
export PATH="$HOME/.docker/bin:/usr/local/bin:$PATH"
docker exec -i qnx-duckdb bash -s -- "$JOBS" <<'EOS'
set -eo pipefail
source "$HOME/qnx800/qnxsdp-env.sh" >/dev/null
cd "$HOME/Documents/duckdb-qnx"
cmake -S duckdb -B build/qnx -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$PWD/qnx.cmake" \
  -DCMAKE_BUILD_TYPE=Release \
  -DOVERRIDE_GIT_DESCRIBE=v2.0.1-0-g8d78114e \
  -DDUCKDB_EXPLICIT_PLATFORM=qnx_arm64 \
  -DBUILD_EXTENSIONS="core_functions;parquet" \
  -DBUILD_UNITTESTS=ON -DBUILD_SHELL=ON \
  -DENABLE_SANITIZER=OFF -DENABLE_UBSAN=OFF
ninja -C build/qnx -j "$1" -k 0
EOS
