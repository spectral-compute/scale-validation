#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# The Makefile hardcodes NVCC as ${CUDAPATH}/bin/nvcc. On NVIDIA targets, scaleenv's
# CUDA_PATH is NVIDIA's toolkit, so use whichever nvcc is first in PATH instead.
args=(CUDAPATH="${CUDA_PATH}" NVCC="$(command -v nvcc)")

# An empty COMPUTE drops the Makefile's single -arch=compute_NN, so NVCCFLAGS can
# list every arch.
if [[ -n "${SCALE_ENV:-}" && "${TEST_GPU_ARCH}" == sm_* ]]; then
    # SCALE's nvcc bug: `-arch=compute_NN -fatbin` runs ptxas on the virtual arch,
    # which exits 0 without writing anything, instead of embedding the PTX. Build
    # only SASS for the real archs instead.
    archs="$(cuda_archs)"
    flags=()
    for arch in ${archs}; do
        flags+=("-gencode=arch=compute_${arch},code=sm_${arch}")
    done
    args+=(COMPUTE= NVCCFLAGS="${flags[*]}")
else
    gencode="$(cuda_gencode_flags)"
    args+=(COMPUTE= NVCCFLAGS="${gencode}")
fi

make -C gpu-burn "${args[@]}"
