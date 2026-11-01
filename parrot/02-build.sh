#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Upstream requires CUDA >= 13.0 (it rejects older nvcc versions in its CMakeLists.txt).
export SCALE_CUDA_VERSION="13.0"

# Without an explicit CUDA_ARCH, upstream asks nvidia-smi for the GPU's architecture.
cmake -S parrot -B build -DCUDA_ARCH="${CUDAARCHS}"
cmake --build build -j"$(nproc)"
