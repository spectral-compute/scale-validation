#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# The native HIP baseline. Upstream has no HIP port: hipify the CUDA chapter, retarget the CMake
# project at HIP, and fix what hipify-perl misses. The WMMA, WGMMA, DPX and PTX benchmarks have no
# HIP equivalent; their kernels build empty, and 03-benchmark.sh doesn't run them.
cd less_slow.cpp
"${ROCM_PATH}/bin/hipify-perl" -inplace less_slow.cu less_slow.cpp
python3 -I "${SCRIPT_DIR}/hip_port.py" .

cmake -B build_release -D CMAKE_BUILD_TYPE=Release \
    -D CMAKE_C_COMPILER="${ROCM_PATH}/llvm/bin/clang" \
    -D CMAKE_CXX_COMPILER="${ROCM_PATH}/llvm/bin/clang++" \
    -D CMAKE_HIP_COMPILER="${ROCM_PATH}/llvm/bin/clang++" \
    -D CMAKE_HIP_ARCHITECTURES="${TEST_GPU_ARCH}"
cmake --build build_release --config Release -j"$(nproc)"
