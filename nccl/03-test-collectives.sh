#!/usr/bin/env bash
# shellcheck disable=2329
. "$(dirname "$0")"/../util/prelude.sh

source "${SCALE_VALIDATION}/util/checks.sh"

# Collectives across two GPUs, checked against the expected results (-c 1),
# from 1 KB to 256 MB. P2P is off: SCALE doesn't make one GPU's writes visible
# to a kernel spinning on another, so NCCL's P2P transport hangs. This uses the
# host shared-memory transport instead.
export LD_LIBRARY_PATH="${PWD}/nccl/build/lib:${LD_LIBRARY_PATH-}"
export NCCL_P2P_DISABLE=1
mkdir -p out

run_collective() {
    local test="$1" type="${2:-float}"
    local out="out/${test}-${type}.txt"
    timeout 600 "nccl-tests/build/${test}_perf" \
        -b 1K -e 256M -f 4 -g 2 -c 1 -n 5 -w 2 -d "${type}" >"${out}" 2>&1
    local status=$?
    cat "${out}"
    [[ ${status} -eq 0 ]] && grep -q 'Out of bounds values : 0 OK' "${out}"
}

for test in all_reduce all_gather broadcast reduce reduce_scatter alltoall sendrecv; do
    check "${test} on two GPUs" run_collective "${test}"
done
# What SGLang's tensor parallelism all-reduces.
check "all_reduce bfloat16 on two GPUs" run_collective all_reduce bfloat16
check_exit
