#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# QUDA takes one arch, which it also uses as a minimum (and as part of its version string,
# which a list breaks), so give it the oldest. 01-patch.sh makes it build for them all.
oldest="$(cuda_oldest_arch)"

args=(
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_CUDA_ARCHITECTURES="${CUDAARCHS}"
    -DCMAKE_INSTALL_PREFIX="install"
    -DQUDA_TARGET_TYPE="CUDA"
    -DQUDA_GPU_ARCH="sm_${oldest}"
    -DSCALE_CUDA_ARCHITECTURES="${CUDAARCHS}"
)

if [ "$(basename "$(realpath "$(which nvcc)")")" == "clang" ]; then
    args+=(
        "-DCMAKE_C_COMPILER=$(realpath "$(which nvcc)")"
        "-DCMAKE_CXX_COMPILER=$(realpath "$(which nvcc)")++"
    )
fi

cmake \
    "${args[@]}" \
    -B"build" \
    "quda"

make -O -C "build" install -j"$(nproc)"
