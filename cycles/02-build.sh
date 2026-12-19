#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Cycles takes a ;-list of sm_NN.
archs="$(cuda_archs)"
cuda_binaries_arch="sm_${archs//$'\n'/;sm_}"

args=(
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_INSTALL_PREFIX="install"
    -DWITH_STRICT_BUILD_OPTIONS=ON

    -DWITH_CYCLES_DEVICE_CUDA=ON
    -DWITH_CYCLES_CUDA_BINARIES=ON
    -DCYCLES_CUDA_BINARIES_ARCH="${cuda_binaries_arch}"
    # On NVIDIA targets, ${CUDA_PATH} (scaleenv's "Using cuda install at ..." pick) might be a runtime-only install.
    # In this case, `find_package(CUDA)` can't see a full toolkit (missing CUDA_INCLUDE_DIRS/CUDA_CUDART_LIBRARY)
    # This is only a problem because cycles calls that explicitly, rather than inferring the cuda toolkit based off of where nvcc is.
    -DCUDA_TOOLKIT_ROOT_DIR="${CUDA_PATH}"

    -DWITH_CYCLES_DEVICE_HIP=OFF
    -DWITH_CYCLES_HIP_BINARIES=OFF
    -DWITH_CYCLES_DEVICE_OPTIX=OFF

    -DWITH_CYCLES_OPENCOLORIO=ON
    -DWITH_CYCLES_HYDRA_RENDER_DELEGATE=OFF
    -DWITH_CYCLES_NANOVDB=OFF
    -DWITH_CYCLES_ALEMBIC=OFF
    -DWITH_CYCLES_OPENVDB=OFF
    -DWITH_CYCLES_USD=OFF
    -DWITH_CYCLES_OSL=OFF
)

cmake \
    "${args[@]}" \
    -B"build" \
    "cycles"

make -O -C "build" install -j"$(nproc)"
