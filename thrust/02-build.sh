#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Configure.
args=(
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_CUDA_COMPILER="nvcc"
    -DCMAKE_INSTALL_PREFIX="install"

    -DTHRUST_DISABLE_ARCH_BY_DEFAULT=On
    "-DTHRUST_ENABLE_COMPUTE_${CUDAARCHS}=On"
)
if [[ -z "${SCALE_ENV:-}" ]]; then
    # Thrust 2.2 predates newer GPUs (e.g. sm_120), and ignores their
    # THRUST_ENABLE_COMPUTE_* option, building for no arch at all. Ask nvcc
    # for the arch directly. (PTX for an older arch isn't enough: the driver
    # can't JIT it when it's older than the toolkit.)
    args+=("-DCMAKE_CUDA_FLAGS=-gencode=arch=compute_${CUDAARCHS},code=sm_${CUDAARCHS}")
fi
cmake \
    "${args[@]}" \
    -B"build" \
    "thrust"

# Build.
cmake --build "build" -j"$(nproc)"
