#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# The OpenMPI project is built against the toolkit, so it's GPU-aware, and AMReX then passes device
# buffers to MPI.
MPI_DIR="$(realpath ../)/openmpi/install"
if [ ! -e "${MPI_DIR}" ]; then
    echo "Please build the OpenMPI third party project first. Use the same working directory." 1>&2
    exit 1
fi

# As ERF's Build/cmake_cuda.sh.
args=(
    -DMPIEXEC_PREFLAGS:STRING=--oversubscribe
    -DCMAKE_BUILD_TYPE:STRING=Release
    -DERF_DIM:STRING=3
    -DERF_ENABLE_MPI:BOOL=ON
    -DERF_ENABLE_CUDA:BOOL=ON
    -DERF_ENABLE_TESTS:BOOL=ON
    -DERF_ENABLE_FCOMPARE:BOOL=ON
    -DERF_ENABLE_DOCUMENTATION:BOOL=OFF
    -DMPI_HOME="${MPI_DIR}"

    -DCMAKE_CUDA_COMPILER=nvcc
    -DCMAKE_CUDA_ARCHITECTURES="${CUDAARCHS}"
    -GNinja
)

cmake "${args[@]}" -B build -S ERF

# -k 0: build as much as possible, for more signal on what's unsupported.
ninja -C build -k 0
