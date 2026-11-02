#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# benchmark_thread_fusion names the global CUDA/HIP vector types instead of FKL's (upstream bug).
patch="${SCRIPT_DIR}/benchmark-thread-fusion-fk-vector-types.patch"
git -C FusedKernelLibrary apply --check "${patch}" 2>/dev/null && git -C FusedKernelLibrary apply "${patch}"

cmake \
    -G Ninja \
    -DENABLE_HIP=OFF \
    -DENABLE_CUDA=ON \
    -DENABLE_CPU=OFF \
    -DENABLE_CPU_MULTITHREAD=ON \
    -DENABLE_BENCHMARK=ON \
    -DBUILD_TEST=OFF \
    -DBUILD_UTEST=OFF \
    -DCUDA_ARCH="${CUDAARCHS}" \
    -DCMAKE_BUILD_TYPE=Release \
    -B build \
    -S FusedKernelLibrary

cmake --build build --config Release
