#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# nccl-tests' bandwidth sweep for each collective on two GPUs, 1 KB to 1 GB,
# without data checking (which skews timings). One CSV row per collective, type
# and size, with the out-of-place and in-place time (us), algorithm bandwidth
# and bus bandwidth (GB/s).
#
# P2P is off by default, as SCALE needs (see 03-test-collectives.sh), so every
# toolchain uses the same host shared-memory transport. Set NCCL_P2P_DISABLE=0
# for the P2P numbers.
export LD_LIBRARY_PATH="${PWD}/nccl/build/lib:${LD_LIBRARY_PATH-}"
export NCCL_P2P_DISABLE="${NCCL_P2P_DISABLE-1}"

results="${RESULTS_DIR:-${PWD}/results}"
mkdir -p "${results}"
p2p=$([[ "${NCCL_P2P_DISABLE}" == 1 ]] && echo noP2P || echo P2P)
stamp="$(date -u +%Y%m%dT%H%M%SZ)"
out="${results}/nccl.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}.${p2p}"
out+=".${stamp}.r${BENCHMARK_REPEAT:-1}.csv"
mkdir -p logs

echo "collective,type,bytes,oop_time_us,oop_algbw,oop_busbw,ip_time_us,ip_algbw,ip_busbw" >"${out}"

failed=()
run() {
    local test="$1" type="$2"
    local log="logs/${test}-${type}.txt"
    if ! timeout 900 "nccl-tests/build/${test}_perf" \
        -b 1K -e 1G -f 4 -g 2 -c 0 -n 20 -w 5 -d "${type}" >"${log}" 2>&1; then
        failed+=("${test} ${type}")
    fi
    cat "${log}"
    # Result rows: size count type redop root, then time algbw busbw #wrong for
    # out-of-place and in-place.
    awk -v t="${test}" -v d="${type}" -v OFS=, \
        '$1 ~ /^[0-9]+$/ && NF >= 13 { print t, d, $1, $6, $7, $8, $10, $11, $12 }' \
        "${log}" >>"${out}"
}

for test in all_reduce all_gather broadcast reduce reduce_scatter alltoall sendrecv; do
    run "${test}" float
done
run all_reduce bfloat16

log "Results in ${out}"
if [[ "$(wc -l <"${out}")" -le 1 ]]; then
    log "No results"
    exit 1
fi
if [[ ${#failed[@]} -gt 0 ]]; then
    log "Failed: ${failed[*]}"
    exit 1
fi
