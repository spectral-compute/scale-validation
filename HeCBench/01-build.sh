#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

cd HeCBench

# Our own preset name, so it can't collide with the upstream cuda-sm<N> presets.
# `;` (arch lists) isn't safe in the preset/build dir name.
ARCHS="${CUDAARCHS#sm_}"
PRESET="scale-cuda-sm${ARCHS//;/-}"
# Upstream expands HECBENCH_CUDA_ARCH unquoted in set_target_properties(), where
# a bare list splits into extra arguments; `\;` keeps it one list value (doubled
# for JSON).
HECBENCH_ARCH="${ARCHS//;/\\\\;}"

cat >CMakeUserPresets.json <<JSON
{
    "version": 3,
    "configurePresets": [{
        "name": "${PRESET}",
        "inherits": "default",
        "cacheVariables": {
            "CMAKE_CUDA_COMPILER": "nvcc",
            "HECBENCH_ENABLE_CUDA": "ON",
            "HECBENCH_ENABLE_HIP": "OFF",
            "HECBENCH_ENABLE_SYCL": "OFF",
            "HECBENCH_ENABLE_OPENMP": "OFF",
            "HECBENCH_CUDA_ARCH": "${HECBENCH_ARCH}"
        }
    }]
}
JSON

# Comment out benchmarks known to fail to compile. These will steadily be addressed.
disable() {
    for b in "$@"; do
        sed -i -E "s/^([[:space:]]*)(${b})[[:space:]]*\$/\1#\2  # SCALE: known failure/" src/CMakeLists.txt
    done
}

# test.sh doesn't export its mode; SCALE_ENV is set by scaleenv.
if [[ -n "${SCALE_ENV:-}" ]]; then
    # mlp: SCALE's cublasLt.h only forward-declares the cublasLt*Opaque_t structs.
    # f16sp, tgvnn: SCALE lacks cuBLAS's 64-bit-integer (_64) API.
    # ssm2: no wmma::load_matrix_sync from float for tf32 fragments.
    # trimul: SCALE's cuda_pipeline.h lacks the __pipeline_* primitives.
    # twell: thread block clusters, wgmma and TMA (sm_90).
    disable prefetch mlp f16sp tgvnn ssm2 trimul twell

    # TEST_GPU_ARCH is a ;-separated list for a fatbin.
    for arch in ${TEST_GPU_ARCH//;/ }; do
        case "$arch" in
        gfx1201) disable blas-fp8gemm attentionMultiHeadKVCache ;;
        sm_120)
            disable quant3MatMul sobol
            # "error: use of undeclared identifier '__NV_ATOMIC_RELAXED'"
            disable michalewicz 'graphB\+' scatter hausdorff lebesgue atomicCAS cc
            # ptxas: the __launch_bounds__(512) kernel calls update_cols, which clang
            # doesn't inline, with a regcount of 255 (> 128).
            disable stiff-ode
            ;;
        esac
    done
fi

export CUDAFLAGS="-Wno-cuda-implicit-real-arch -Wno-unused-command-line-argument -Wno-write-strings"
python3 tools/hecbench --verbose build --preset "$PRESET"
