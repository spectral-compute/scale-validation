#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Upstream needs the CUDA 12 API: CUDA 13.0 changed cuCtxCreate's signature (NVIDIA's 13.0 rejects
# it too). SCALE_CUDA_VERSION only reaches the TUs SCALE compiles, and most of the CUDA code is in
# less_slow.cpp, which the host compiler builds, so that needs the version macros as well.
export SCALE_CUDA_VERSION=12.9
export CXXFLAGS="${CXXFLAGS:-} -D__SCALE_CUDA_VER_MAJOR__=12 -D__SCALE_CUDA_VER_MINOR__=9"

# Upstream's instructions, run from the checkout: the PTX benchmarks load the .ptx files from the
# working directory, which the build copies into build_release.
cd less_slow.cpp
cmake -B build_release -D CMAKE_BUILD_TYPE=Release
cmake --build build_release --config Release -j"$(nproc)"
