#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh
. "${SCALE_VALIDATION}/util/checks.sh"

python3 -m venv venv
# lit runs libcudacxx's tests; PyYAML is for the packaging preset's tests of
# CCCL's CI tooling (ci/inspect_changes.py).
venv/bin/pip install --quiet lit pyyaml

# shellcheck source=common.bash
. "${SCRIPT_DIR}/common.bash"

# The packaging preset's examples hardcode sm_75, which only runs on newer GPUs
# via PTX JIT, and fails when the driver is older than the toolkit.
sed -i "s/-DCMAKE_CUDA_ARCHITECTURES=75/-DCMAKE_CUDA_ARCHITECTURES=${CCCL_ARCH}/" \
    cccl/examples/CMakeLists.txt

if [[ -n "${SCALE_ENV:-}" ]]; then
    # These tests check the PTX/SASS NVCC emits, using cuobjdump, which SCALE
    # doesn't have (and AMD GPUs don't run SASS). They're only built when
    # LLVM's FileCheck is installed.
    sed -i '/add_subdirectory(\(atomic\|simd\)_codegen)/d' \
        cccl/libcudacxx/test/CMakeLists.txt
fi

# Each upstream preset gets its own build dir and check, so a component that
# fails to configure or build doesn't hide the status of the others.
#
# Not built:
#  - cccl-c-parallel-v2: JIT-compiles to PTX with its own statically-linked
#    LLVM (fetched and built from source), so it can't target non-NVIDIA GPUs.
#  - libcudacxx-nvrtc*: needs NVIDIA's NVRTC to compile the tests to PTX.
#  - libcudacxx-codegen: checks the PTX/SASS NVCC emits for atomics.
#  - Python (cuda.cccl): needs NVIDIA's cuda-python/cuda-bindings wheels.

# shellcheck disable=SC2329 # Invoked via check.
build_component() {
    local preset="$1"
    shift
    configure_preset "${preset}" "$@" && build_preset "${preset}"
}

check "libcudacxx" build_component libcudacxx
# The libcudacxx lit suite again, but compiled at runtime with NVRTC.
check "libcudacxx-nvrtc" build_component libcudacxx-nvrtc
check "cub" build_component cub
# Includes the CPU (cpp/omp/tbb) backends, like upstream's thrust preset.
check "thrust" build_component thrust
# NCCL and cuFile tests need NVIDIA's libraries, which SCALE doesn't provide.
check "cudax" build_component cudax \
    -Dcudax_ENABLE_NCCL=OFF \
    -Dcudax_ENABLE_CUFILE=OFF
check "cccl-c-parallel" build_component cccl-c-parallel
check "cccl-c-stf" build_component cccl-c-stf
check "nvbench-helper" build_component nvbench-helper
check "packaging" build_component packaging

check_exit
