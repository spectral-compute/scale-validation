#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

RESULTS_DIR="${RESULTS_DIR:-$(realpath .)/results}"
mkdir -p "$RESULTS_DIR"
out="$RESULTS_DIR/cv-cuda.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}"
out+=".$(date -u +%Y%m%d%H%M%S).r${BENCHMARK_REPEAT:-1}.csv"

cd CV-CUDA/build-dev-bench/bin

# Upstream's default `basic` tier, C++ only: the Python benchmarks need
# NVIDIA's torch and cupy wheels and a cvcuda wheel from PyPI. Validation
# only rejects noisy results; we want the numbers either way.
../../../venv/bin/python run_bench.py \
    --lang cpp \
    --no-color \
    --skip-validation \
    --output "$out"

if [[ ! -f "$out" || "$(wc -l <"$out")" -le 1 ]]; then
    log "run_bench.py produced no results"
    exit 1
fi
