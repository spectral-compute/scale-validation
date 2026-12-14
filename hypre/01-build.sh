#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# hypre v2.33.0 uses the CUDA 12 cudaMemPrefetchAsync (with an int device).
# TODO: Check whether a newer upstream release supports CUDA 13, so this can go.
export SCALE_CUDA_VERSION="12.8"

MPI_DIR="$(realpath ../)/openmpi/install"
if [ ! -e "${MPI_DIR}" ]; then
    echo "Please build the OpenMPI third party project first. Use the same working directory." 1>&2
    exit 1
fi

cp -r "hypre" "build"

CC="$(which gcc)"
export CC

# hypre takes a space-separated list of compute capabilities.
gpu_archs="$(cuda_archs)"

args=(
    --with-cuda
    --with-gpu-arch="${gpu_archs//$'\n'/ }"

    --enable-unified-memory
    --disable-onemklsparse
    --disable-onemklblas
    --disable-onemklrand

    --with-MPI-include="${MPI_DIR}/include"
    --with-MPI-libs="mpi"
    --with-MPI-lib-dirs="${MPI_DIR}/lib"
)

(
    cd "build/src"
    ./configure "${args[@]}"
    make test -j"$(nproc)" -O
)
