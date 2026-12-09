# Shared setup for the SGLang benchmarks. Source from the test workdir.

source .venv/bin/activate
source "${SCRIPT_DIR}/../util/kernel-cache.sh"
source "${SCRIPT_DIR}/../util/runtime-env.sh"

RESULTS_DIR="${RESULTS_DIR:-/tmp/ci_benchmarks}"
mkdir -p "${RESULTS_DIR}"

# Small enough for a 16GB card. Dummy weights: performance doesn't depend on
# them, and only the config and tokenizer get downloaded.
SGLANG_BENCH_MODEL="${SGLANG_BENCH_MODEL:-Qwen/Qwen2.5-1.5B-Instruct}"
bench_args=(--model-path "${SGLANG_BENCH_MODEL}" --load-format dummy)

# The same SGLang configuration on every toolchain, so they run the same code.
# Triton attention and torch sampling, which SGLang has on CUDA and ROCm alike
# (FlashInfer's are CUDA-only).
bench_args+=(--attention-backend triton --sampling-backend pytorch)
# Decode CUDA graphs up to 128 requests. SGLang's default for GPUs under 20GB
# is 8, which leaves most batched decode without graphs.
bench_args+=(--cuda-graph-max-bs-decode 128)
# CuTe DSL kernels emit NVIDIA binaries: FlashInfer's CUDA norms rather than
# its CuTe DSL ones, and torch's native implementations of some ops.
export FLASHINFER_USE_CUDA_NORM=1
export TORCH_DISABLE_NATIVE_JIT=1

# aiter's kernels are CDNA-only, and SGLang uses them by default on ROCm (as
# upstream's RDNA image notes).
if [[ "${BENCHMARK_COMPILER:-}" == "hip" && "${TEST_GPU_ARCH}" == gfx1* ]]; then
    export SGLANG_USE_AITER=0
fi

# Extra server arguments, e.g. SGLANG_BENCH_ARGS="--attention-backend flashinfer".
read -ra extra_args <<<"${SGLANG_BENCH_ARGS:-}"
bench_args+=("${extra_args[@]}")

# One file per toolchain, arch and repeat, as benchmark.py's -n runs share a
# RESULTS_DIR.
results_file() {
    echo "${RESULTS_DIR}/sglang-$1.${BENCHMARK_COMPILER:-scale}.${TEST_GPU_ARCH}.$(date '+%Y%m%d-%H%M%S').r${BENCHMARK_REPEAT:-1}.jsonl"
}

# Fail if a benchmark wrote nothing, rather than "pass" with no data.
check_results() {
    if [[ ! -s "$1" ]]; then
        log "No results in $1"
        exit 1
    fi
}
