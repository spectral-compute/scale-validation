#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

cd CV-CUDA

# Upstream's `dev` preset: a Release build of the library and its C++ test
# suite. It leaves out the Python bindings, whose tests need NVIDIA's cupy and
# torch wheels. We swap the preset's `native` arch for ours and point it at
# whichever nvcc is on PATH.
cmake --preset dev \
    -DCMAKE_CUDA_ARCHITECTURES="${CUDAARCHS}" \
    -DCMAKE_CUDA_COMPILER=nvcc
# -k 0: build as much as possible, like the MAKEFLAGS test.sh sets for make.
cmake --build --preset dev -- -k 0
