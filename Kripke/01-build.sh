#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# As the LLNL benchmark's CUDA build (software.llnl.gov/benchmarks/11_kripke), using the bundled
# RAJA/CHAI/Umpire/camp, without MPI or Caliper.
args=(
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_CUDA_COMPILER=nvcc
    -DCMAKE_CUDA_ARCHITECTURES="${CUDAARCHS}"
    -DCMAKE_CUDA_FLAGS=--extended-lambda
    -DENABLE_CHAI=ON
    -DENABLE_CUDA=ON
    -GNinja
)

cmake "${args[@]}" -B build -S Kripke
cmake --build build
