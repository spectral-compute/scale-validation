#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

GENCODE="-gencode=arch=compute_${CUDAARCHS},code=sm_${CUDAARCHS}"
# The Makefiles default to $CUDA_HOME/bin/nvcc, which scaleenv for NVIDIA
# targets points at the CUDA install, not SCALE.
NVCC="$(command -v nvcc)"

# NCCL_UNITY_BUILD (patches/06-unity-build.patch) compiles the device code as
# one translation unit, which takes a while but avoids SCALE's -rdc bug.
#
# CUDARTLIB=cudart: SCALE's libcudart_static.a is a linker script for the
# shared library, so the weak fallbacks NCCL compiles in for a static runtime
# (enhcompat.cc, all returning cudaErrorStubLibrary) would never be replaced,
# and NCCL in CUDA graphs would fail.
make -C nccl -j"$(nproc)" src.build \
    CUDA_HOME="${CUDA_HOME}" NVCC="${NVCC}" NVCC_GENCODE="${GENCODE}" \
    NCCL_UNITY_BUILD=1 CUDARTLIB=cudart

make -C nccl-tests -j"$(nproc)" MPI=0 \
    CUDA_HOME="${CUDA_HOME}" NVCC="${NVCC}" NCCL_HOME="${PWD}/nccl/build" \
    NVCC_GENCODE="${GENCODE}"
