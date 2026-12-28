#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# HeCBench requires `dvc` as part of its data management
# We recommend installing via pipx or uv
# See: https://doc.dvc.org/install/linux

do_clone HeCBench https://github.com/ORNL/HeCBench.git "$(get_version HeCBench)"

(cd HeCBench && dvc pull)

# flip's double-precision run needs two arrays of 8 GiB, which don't fit on a 16 GB
# card, and it doesn't check its allocations. 512^3 elements need 2 GiB.
if [[ "${TEST_GPU_ARCH}" == "gfx1201" ]]; then
    sed -i '/"flip": \[/,/^    \]/s/"1024"/"512"/' HeCBench/src/scripts/benchmarks/subset.json
fi

# On a hung GPU every program runs into the runner's 10-minute limit. Stop after three
# in a row, keep the results so far and fail.
if ! grep -q MAX_TIMEOUTS_IN_A_ROW HeCBench/tools/hecbench; then
    patch -p1 -d HeCBench <"${SCRIPT_DIR}/stop-after-timeouts.patch"
fi
