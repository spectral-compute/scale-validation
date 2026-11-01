#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# ERF's native HIP backend, for comparison (as ERF's Build/cmake_hip.sh). Only erf_exec is built.
args=(
    -DMPIEXEC_PREFLAGS:STRING=--oversubscribe
    -DCMAKE_BUILD_TYPE:STRING=Release
    -DERF_DIM:STRING=3
    -DERF_ENABLE_MPI:BOOL=ON
    -DERF_ENABLE_HIP:BOOL=ON
    -DERF_ENABLE_DOCUMENTATION:BOOL=OFF

    -DAMReX_AMD_ARCH="${TEST_GPU_ARCH}"
    -DCMAKE_C_COMPILER="${ROCM_PATH}/llvm/bin/clang"
    -DCMAKE_CXX_COMPILER="${ROCM_PATH}/llvm/bin/clang++"
    -GNinja
)

cmake "${args[@]}" -B build -S ERF
ninja -C build erf_exec
