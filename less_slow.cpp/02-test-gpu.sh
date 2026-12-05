#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# The GPU chapter's benchmarks: CUDA C++ tensor-core and scalar kernels, PTX tensor-core kernels,
# Thrust and CUB sorts, and cuBLAS GEMMs. Google Benchmark reports failures (SkipWithError) in its
# output but still exits 0, so check the JSON. The PTX benchmarks skip themselves on GPUs older than
# their kernels' target, as they do on NVIDIA.
#
# Left out:
# - cublaslt_tops (FP8 GEMMs) throws, killing the run, on GPUs without FP8 cuBLASLt kernels (such
#   as NVIDIA's before Ada, and RDNA3).
# - Under SCALE, the PTX benchmarks: SCALE can't JIT standalone PTX modules (cuModuleLoad of a
#   .ptx file).
filter='theoretic_tops_cuda|sorting_with_(thrust|cub)|cublas_tops'
if [[ -z "${SCALE_ENV:-}" ]]; then
    filter="${filter}|theoretic_tops_ptx"
fi

cd less_slow.cpp/build_release
./less_slow --benchmark_filter="^(${filter})" --benchmark_out=gpu.json --benchmark_out_format=json

python3 - gpu.json <<'PY'
import json, sys

runs = json.load(open(sys.argv[1]))["benchmarks"]
bad = [r for r in runs if r.get("error_occurred")
       and not r["error_message"].startswith("Insufficient compute capability")]
for r in bad:
    print(f"FAIL {r['name']}: {r['error_message']}")
print(f"{len(runs)} runs, {len(bad)} failed")
sys.exit(1 if bad or not runs else 0)
PY
