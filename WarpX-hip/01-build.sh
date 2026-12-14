#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# scaleenv points ROCM_PATH, HIPCXX and CMAKE_PREFIX_PATH at SCALE's shoulder/ (its HIP front-end and ROCm-compatible
# libraries) when the toolkit ships one. AMReX's HIP backend needs rocrand, rocprim and hiprand CMake packages from
# there.
if [[ -z "${SHOULDER:-}" ]]; then
    echo "This toolkit has no HIP front-end (shoulder/), so there's nothing to test." 1>&2
    exit 1
fi

# As WarpX's documented HIP build: 3D, one GPU, no MPI. AMReX's HIP backend compiles its .cpp files as HIP, so the
# C++ compiler is the HIP clang.
args=(
    -DCMAKE_BUILD_TYPE=Release
    -DWarpX_COMPUTE=HIP
    -DWarpX_DIMS=3
    -DWarpX_PRECISION=DOUBLE
    -DWarpX_MPI=OFF
    -DWarpX_OPENPMD=OFF
    -DWarpX_FFT=OFF
    -DWarpX_QED=ON
    -DWarpX_PYTHON=OFF
    -DWarpX_amrex_src="$(realpath amrex)"
    -DWarpX_picsar_src="$(realpath picsar)"

    -DCMAKE_C_COMPILER="${SHOULDER}/bin/amdclang"
    -DCMAKE_CXX_COMPILER="${SHOULDER}/bin/amdclang++"
    -DCMAKE_HIP_ARCHITECTURES="${TEST_GPU_ARCH}"
    -DAMReX_AMD_ARCH="${TEST_GPU_ARCH}"
    -GNinja
)

cmake "${args[@]}" -B build -S warpx

# -k 0: build as much as possible, for more signal on what's unsupported.
ninja -C build -k 0 app_3d
