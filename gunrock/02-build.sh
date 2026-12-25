#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

args=(
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_CUDA_COMPILER=nvcc
    -DCMAKE_CUDA_ARCHITECTURES="${CUDAARCHS}"

    -DESSENTIALS_NVIDIA_BACKEND=ON
    -DESSENTIALS_AMD_BACKEND=OFF
    -DESSENTIALS_BUILD_TESTS=ON

    -DFETCHCONTENT_SOURCE_DIR_CCCL="$(realpath cccl)"
    -DFETCHCONTENT_SOURCE_DIR_CMAKE_MODULES="$(realpath cmake-modules)"
    -GNinja
)

cmake "${args[@]}" -B build -S gunrock

# -k 0: build as much as possible, for more signal on what's unsupported.
ninja -C build -k 0
