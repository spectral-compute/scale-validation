#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# FKL's native HIP backend, configured as upstream's ROCm CI does.
patch="${SCRIPT_DIR}/benchmark-thread-fusion-fk-vector-types.patch"
git -C FusedKernelLibrary apply --check "${patch}" 2>/dev/null && git -C FusedKernelLibrary apply "${patch}"

cmake \
    -G Ninja \
    -DENABLE_HIP=ON \
    -DENABLE_CUDA=OFF \
    -DENABLE_CPU=OFF \
    -DENABLE_CPU_MULTITHREAD=ON \
    -DENABLE_BENCHMARK=ON \
    -DBUILD_TEST=OFF \
    -DBUILD_UTEST=OFF \
    -DCMAKE_CXX_COMPILER="${ROCM_PATH}/bin/amdclang++" \
    -DCMAKE_HIP_COMPILER="${ROCM_PATH}/bin/amdclang++" \
    -DCMAKE_HIP_ARCHITECTURES="${TEST_GPU_ARCH}" \
    -DCMAKE_BUILD_TYPE=Release \
    -B build \
    -S FusedKernelLibrary

cmake --build build --config Release
