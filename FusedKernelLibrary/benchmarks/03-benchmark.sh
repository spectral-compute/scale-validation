#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# Upstream's benchmarks write CSVs (times in ms, from GPU events) to the working directory.
OUT="${RESULTS_DIR:-$(realpath .)}/fkl.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}.$(date -u +%Y%m%d%H%M%S)"
BIN="$(realpath build/bin)"
SUFFIX=cu
[[ "${BENCHMARK_COMPILER:-}" == hip ]] && SUFFIX=hip
mkdir -p "${OUT}"
cd "${OUT}"
for b in horizontal_fusion latency_hiding numinstructions_x_operation thread_fusion; do
    "${BIN}/benchmark_${b}_${SUFFIX}" | tee "${b}.log"
done

if ! ls ./*.csv >/dev/null 2>&1; then
    echo "No benchmark results in ${OUT}" >&2
    exit 1
fi
