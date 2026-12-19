#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

#for nvcc:
#    -DCMAKE_CXX_COMPILER=$PWD/kokkos/bin/nvcc_wrapper \

# Kokkos takes one (named) arch: the oldest. clang gets a device pass for each other one.
KOKKOS_ARCH="$(kokkos_cuda_arch)"
EXTRA_ARCH_FLAGS="$(kokkos_extra_cuda_arch_flags)"

args=(
    -DCMAKE_BUILD_TYPE=Release
    -DKokkos_ENABLE_CUDA=ON
    "-DKokkos_ARCH_${KOKKOS_ARCH}=ON"
    -DCMAKE_CXX_COMPILER=clang++
    -DKokkos_ENABLE_TESTS=ON
    -DCMAKE_CUDA_FLAGS="-DSCALE_WARP_SIZE=32"
    -DCMAKE_CXX_FLAGS="-DSCALE_WARP_SIZE=32 ${EXTRA_ARCH_FLAGS}"
    -DCMAKE_C_FLAGS="-DSCALE_WARP_SIZE=32"
)

cmake \
    "${args[@]}" \
    -B"build" \
    "kokkos"

make -O -C "build" -j"$(nproc)"
