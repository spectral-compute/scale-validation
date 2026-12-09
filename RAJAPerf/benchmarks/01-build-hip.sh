#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# RAJAPerf's native HIP backend, for comparison: as RAJAPerf's scripts/lc-builds/toss4_amdclang.sh
# (the MPI-less variant of the benchmark's toss4_cray-mpich_amdclang.sh). RAJA assumes 64-wide
# wavefronts unless told otherwise.
WAVESIZE=32
if [[ "${TEST_GPU_ARCH}" == gfx9* ]]; then
    WAVESIZE=64
fi
args=(
    -DCMAKE_BUILD_TYPE=Release
    -DROCM_ROOT_DIR="${ROCM_PATH}"
    -DHIP_ROOT_DIR="${ROCM_PATH}/hip"
    -DHIP_PATH="${ROCM_PATH}/llvm/bin"
    -DCMAKE_C_COMPILER="${ROCM_PATH}/llvm/bin/amdclang"
    -DCMAKE_CXX_COMPILER="${ROCM_PATH}/llvm/bin/amdclang++"
    -DCMAKE_HIP_ARCHITECTURES="${TEST_GPU_ARCH}"
    -DGPU_TARGETS="${TEST_GPU_ARCH}"
    -DAMDGPU_TARGETS="${TEST_GPU_ARCH}"
    -DBLT_CXX_STD=c++20
    -C RAJAPerf-Benchmark/RAJAPerf/tpl/RAJA/host-configs/lc-builds/toss4/hip_3_X.cmake
    -DENABLE_HIP=ON
    -DRAJA_HIP_WAVESIZE="${WAVESIZE}"
    -DENABLE_OPENMP=ON
    -DENABLE_CUDA=OFF
    -GNinja
)

cmake "${args[@]}" -B build -S RAJAPerf-Benchmark/RAJAPerf
ninja -C build raja-perf.exe
