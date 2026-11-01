#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Prefer the OpenMPI project (built against the toolkit, so GPU-aware) when it has been built in the
# same working directory; otherwise fall back to the system MPI.
MPI_ARGS=()
MPI_DIR="$(realpath ../)/openmpi/install"
if [ -e "${MPI_DIR}" ]; then
    echo "Found OpenMPI project at ${MPI_DIR}"
    MPI_ARGS=(-DMPI_HOME="${MPI_DIR}")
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

    -DCMAKE_CUDA_COMPILER=nvcc
    -DCMAKE_CUDA_ARCHITECTURES="${CUDAARCHS}"
    -GNinja
)

cmake "${args[@]}" "${MPI_ARGS[@]}" -B build -S ERF

# -k 0: build as much as possible, for more signal on what's unsupported.
ninja -C build -k 0
