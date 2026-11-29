#!/usr/bin/env bash
# Copy the QNX DuckDB build to the guest's /tmp/duck and run a command there.
#   ./run-qnx.sh push            strip + copy duckdb, unittest, libduckdb.so
#   ./run-qnx.sh 'CMD'           run CMD on the guest in /tmp/duck
set -euo pipefail
KEY="${QNX_SSH_KEY:-$HOME/.ssh/qnx_qemu_ed25519}"
KNOWN="$HOME/qnxprojects/targets/qemu-qnx800-aarch64le/known_hosts"
O=(-q -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$KNOWN" -i "$KEY")
export PATH="$HOME/.docker/bin:/usr/local/bin:$PATH"
if [[ "${1:-}" == push ]]; then
  docker exec qnx-duckdb bash -lc 'source $HOME/qnx800/qnxsdp-env.sh >/dev/null
    cd $HOME/Documents/duckdb-qnx && mkdir -p build/run
    ntoaarch64-strip -o build/run/duckdb build/qnx/duckdb
    ntoaarch64-strip -o build/run/unittest build/qnx/test/unittest
    ntoaarch64-strip -o build/run/libduckdb.so build/qnx/src/libduckdb.so'
  ssh "${O[@]}" -p 2222 root@localhost 'mkdir -p /tmp/duck'
  scp "${O[@]}" -P 2222 build/run/duckdb build/run/unittest build/run/libduckdb.so root@localhost:/tmp/duck/
  exit 0
fi
ssh "${O[@]}" -p 2222 root@localhost "cd /tmp/duck && export LD_LIBRARY_PATH=/tmp/duck && $1"
