#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# GROMACS's native HIP backend, for comparison. Configured as in ../02-build.sh, following the HIP
# section of GROMACS's install guide.
args=(
    -DCMAKE_HIP_COMPILER="${ROCM_PATH}/bin/amdclang++"
    -DCMAKE_PREFIX_PATH="${ROCM_PATH}"
    -DGMX_GPU=HIP
    -DGMX_HIP_TARGET_ARCH="${TEST_GPU_ARCH}"

    -DCMAKE_INSTALL_PREFIX="install"
    -DCMAKE_BUILD_TYPE=RelWithDebInfo
    -DGMX_BUILD_OWN_FFTW=ON
    -DCMAKE_DISABLE_FIND_PACKAGE_MPI=ON
    -DGMX_THREAD_MPI=ON
    -DGMX_MPI=OFF
    -DGMX_PYTHON_PACKAGE=OFF
    -DGMX_NNPOT=OFF
)

cmake "${args[@]}" -B build -S gromacs

make -O -C build -j"$(nproc)" install
