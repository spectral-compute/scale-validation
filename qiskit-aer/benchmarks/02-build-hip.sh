#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# qiskit-aer's native ROCm backend, for comparison. Built as upstream's CONTRIBUTING.md describes:
# the top-level CMakeLists.txt only reads AER_THRUST_BACKEND=ROCM from the command line.
CONAN_USER_HOME="$(realpath .)"
export CONAN_USER_HOME

python3 -m venv venv
venv/bin/pip install -U pip wheel
PATH="$(realpath venv/bin):${PATH}"

cd qiskit-aer
pip install -U -c constraints.txt -r requirements-dev.txt pybind11 ninja

# Like upstream's CI: Conan 1.x predates ROCm's clang, so add its version to the known ones.
conan config init --force
CLANG_MAJOR="$("${ROCM_PATH}/llvm/bin/clang" -dumpversion | cut -d. -f1)"
sed -i -E '/^    clang:/,/\]/ s/"17"\]/"17", "'"${CLANG_MAJOR}"'"]/' "${CONAN_USER_HOME}/.conan/settings.yml"

# Upstream bug: the module is built as C++14, but ROCm 7's rocPRIM requires C++17.
sed -i 's/CXX_STANDARD 14/CXX_STANDARD 17/' cmake/FindPybind11.cmake
# Upstream bug: warpSize isn't constexpr since ROCm 7. The kernels assume 32-lane logical warps
# (shuffles of width 32), as the CUDA build does.
sed -i 's/#define _WS warpSize/#define _WS 32/' src/misc/gpu_static_properties.hpp

QISKIT_AER_PACKAGE_NAME=qiskit-aer-gpu-rocm python setup.py bdist_wheel -- \
    -DAER_THRUST_BACKEND=ROCM \
    -DAER_MPI=OFF \
    -DAER_ROCM_ARCH="${TEST_GPU_ARCH}"
pip install --force-reinstall dist/qiskit_aer_gpu_rocm-*.whl
