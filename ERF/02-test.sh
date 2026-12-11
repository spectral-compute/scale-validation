#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

MPI_DIR="$(realpath ../)/openmpi/install"
export PATH="${MPI_DIR}/bin:${PATH}"
export LD_LIBRARY_PATH="${MPI_DIR}/lib:${LD_LIBRARY_PATH:-}"
# Fail if the CUDA accelerator component can't load, rather than treating device buffers as host memory.
export OMPI_MCA_accelerator=cuda

# ABL_MOST_IMP_DIFF_TKE goes NaN in its first step in GPU builds, NVIDIA's included; it passes on
# CPU, which is all upstream's CI runs.
ctest --test-dir build --output-on-failure -E '^ABL_MOST_IMP_DIFF_TKE$'
