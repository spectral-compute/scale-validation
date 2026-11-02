#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# As upstream's Linux CUDA CI. The CPU backend is tested by separate CPU-only CI jobs.
cmake \
    -G Ninja \
    -DENABLE_HIP=OFF \
    -DENABLE_CUDA=ON \
    -DENABLE_CPU=OFF \
    -DENABLE_CPU_MULTITHREAD=ON \
    -DCUDA_ARCH="${CUDAARCHS}" \
    -DCMAKE_BUILD_TYPE=Release \
    -B build \
    -S FusedKernelLibrary

cmake --build build --config Release
