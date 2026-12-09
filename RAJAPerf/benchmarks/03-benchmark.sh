#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# The benchmark's tier 1 throughput sweep, by its own run_tier_h100.sh (one GPU, so no Slurm), then
# one CSV of its per-run outputs (see collate.py). BENCHMARK_TIER overrides the tier (tier1 or
# tier2).
TIER="${BENCHMARK_TIER:-tier1}"
OUT="${RESULTS_DIR:-$(realpath .)}/rajaperf.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}.${TIER}.$(date -u +%Y%m%d%H%M%S)"
RPB=RAJAPerf-Benchmark/RPB-$(get_version RAJAPerf)

rm -rf bench
mkdir bench
ln -s "$(realpath build/bin)" bench/bin
# shellcheck disable=SC2016 # Literal ${...} in the upstream script.
sed -e 's/^salloc \${ALLOC_ARGS} bash -lc/bash -c/' -e 's/srun \${RUN_ARGS} //' \
    "${RPB}/scripts/run_tier_h100.sh" >bench/run_tier.sh
(cd bench && bash ./run_tier.sh "${TIER}")

mkdir -p "${OUT}"
cp -r bench/RPBenchmark_H100_"${TIER}"/. "${OUT}"
python3 "$(dirname "$0")"/collate.py "${OUT}" >"${OUT}.csv"
if [[ $(wc -l <"${OUT}.csv") -le 1 ]]; then
    log "No results"
    exit 1
fi
