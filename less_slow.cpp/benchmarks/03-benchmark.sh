#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# The GPU benchmarks every toolchain can run: scalar FMA-like kernels, Thrust/CUB sorts and BLAS
# GEMMs. Throughputs are in the JSON's TOP (operations/s) and items_per_second counters.
RESULTS_DIR="${RESULTS_DIR:-$PWD/results}"
mkdir -p "${RESULTS_DIR}"
out="${RESULTS_DIR}/less_slow.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}.$(date -u +%Y%m%d%H%M%S).json"

cd less_slow.cpp/build_release
./less_slow \
    --benchmark_filter='^(theoretic_tops_cuda/[a-z0-9]+_sm60fma|sorting_with_(thrust|cub)|cublas_tops)' \
    --benchmark_out="${out}" --benchmark_out_format=json

python3 - "${out}" <<'PY'
import json, sys

runs = json.load(open(sys.argv[1]))["benchmarks"]
bad = [r for r in runs if r.get("error_occurred")]
for r in bad:
    print(f"FAIL {r['name']}: {r['error_message']}")
sys.exit(1 if bad or not runs else 0)
PY
