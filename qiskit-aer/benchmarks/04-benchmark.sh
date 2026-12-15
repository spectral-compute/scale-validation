#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

OUT="${RESULTS_DIR:-$(realpath .)}/qiskit-aer.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}.$(date -u +%Y%m%d%H%M%S).csv"

# Not from the source directory: it has an unbuilt qiskit_aer package.
source venv/bin/activate
python "$(dirname "$0")"/bench.py --out "${OUT}"
cat "${OUT}"
