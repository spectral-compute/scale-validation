#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# Kripke's native HIP backend, for comparison: as its host-configs/llnl-toss4-MI300A-rocm6-adams.cmake
# without MPI. RAJA assumes 64-wide wavefronts unless told otherwise.
WAVESIZE=32
if [[ "${TEST_GPU_ARCH}" == gfx9* ]]; then
    WAVESIZE=64
fi
args=(
    -DCMAKE_BUILD_TYPE=Release
    -DRAJA_COMPILER=RAJA_COMPILER_CLANG
    -DCMAKE_C_COMPILER="${ROCM_PATH}/llvm/bin/amdclang"
    -DCMAKE_CXX_COMPILER="${ROCM_PATH}/llvm/bin/amdclang++"
    -DCMAKE_CXX_FLAGS_RELEASE="-O3 -ffast-math"
    -DROCM_ROOT_DIR="${ROCM_PATH}"
    -DROCM_PATH="${ROCM_PATH}"
    -DHIP_ROOT_DIR="${ROCM_PATH}/hip"
    -DHIP_PATH="${ROCM_PATH}/llvm/bin"
    -DCMAKE_HIP_ARCHITECTURES="${TEST_GPU_ARCH}"
    -DGPU_TARGETS="${TEST_GPU_ARCH}"
    -DAMD_GPU_TARGETS="${TEST_GPU_ARCH}"
    -DRAJA_HIP_WAVESIZE="${WAVESIZE}"
    -DENABLE_CHAI=ON
    -DENABLE_HIP=ON
    -GNinja
)

cmake "${args[@]}" -B build -S Kripke
cmake --build build
