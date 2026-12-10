#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Passing the architecture explicitly also matters at project() time: without it, CMake's
# architecture probe fails with SCALE's nvcc on NVIDIA targets.
cmake -B build -S CUDA_Monte_Carlo_Options_Pricing \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_CUDA_COMPILER=nvcc \
    -DCMAKE_CUDA_ARCHITECTURES="${CUDAARCHS}" \
    -GNinja

# -k 0: build as much as possible, for more signal on what's unsupported.
ninja -C build -k 0
