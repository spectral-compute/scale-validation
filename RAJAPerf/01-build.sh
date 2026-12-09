#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# As RAJAPerf's scripts/lc-builds/toss4_nvcc_gcc.sh (the MPI-less variant of the benchmark's
# toss4_mvapich2_nvcc_gcc.sh).
args=(
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_CUDA_COMPILER=nvcc
    -DCMAKE_CUDA_ARCHITECTURES="${CUDAARCHS}"
    -DBLT_CXX_STD=c++20
    -C RAJAPerf-Benchmark/RAJAPerf/tpl/RAJA/host-configs/lc-builds/toss4/gcc_X.cmake
    -DENABLE_OPENMP=On
    -DENABLE_CUDA=On
    -GNinja
)

cmake "${args[@]}" -B build -S RAJAPerf-Benchmark/RAJAPerf

# -k 0: build as much as possible, for more signal on what's unsupported.
ninja -C build -k 0
