#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# The benchmarks need nvbench installed. Build it the way upstream's devel
# image does (docker/Dockerfile.devel.deps), at the commits pinned there, but
# into a local prefix.
pin() {
    sed -n "s/^ARG $1=//p" CV-CUDA/docker/Dockerfile.devel.deps
}
do_clone nvbench https://github.com/NVIDIA/nvbench.git "$(pin NVBENCH_COMMIT)"

# test.sh doesn't export its mode; SCALE_ENV is set by scaleenv.
if [[ -n "${SCALE_ENV:-}" ]]; then
    # nvbench insists the CUDA host compiler matches CXX. SCALE's nvcc is
    # clang for host code too, whatever -ccbin says, so use its clang++.
    # nvbench also passes -Xcompiler=-Wconversion -Xcompiler=-Werror. NVIDIA's
    # nvcc doesn't apply those to device code (and gcc's -Wconversion doesn't
    # imply -Wsign-conversion), but SCALE's does, failing on clock64().
    host_args=(-DCMAKE_CXX_COMPILER=clang++ -DNVBench_ENABLE_WERROR=OFF)
else
    host_args=()
fi
cmake -S nvbench -B nvbench/build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${PWD}/nvbench-install" \
    -DCMAKE_CUDA_ARCHITECTURES="${CUDAARCHS}" \
    -DCMAKE_CUDA_COMPILER=nvcc \
    "${host_args[@]}" \
    -Drapids-cmake-sha="$(pin RAPIDS_CMAKE_SHA)" \
    -DNVBench_ENABLE_CUPTI=OFF \
    -DNVBench_ENABLE_TESTING=OFF \
    -DNVBench_ENABLE_EXAMPLES=OFF
cmake --build nvbench/build --target install

# run_bench.py needs pandas, at the version upstream pins.
python3 -m venv venv
venv/bin/pip install "pandas==$(sed -n 's/^pandas=//p' CV-CUDA/versions.env)"

cd CV-CUDA

# As build.sh does: bench/python installs generated requirements files.
bash generate_requirements.sh

# Upstream's `dev-bench` preset: `dev` (see ../01-build.sh) plus the C++ and
# Python benchmarks.
cmake --preset dev-bench \
    -DCMAKE_CUDA_ARCHITECTURES="${CUDAARCHS}" \
    -DCMAKE_CUDA_COMPILER=nvcc \
    -DCMAKE_PREFIX_PATH="$(realpath ../nvbench-install)"
# -k 0: build as much as possible, like the MAKEFLAGS test.sh sets for make.
cmake --build --preset dev-bench -- -k 0

# Upstream bug: bench/cpp/CMakeLists.txt copies bench/_internal into the build
# tree module by module, and misses raw_capture.py, which run_bench.py imports.
cp -n bench/_internal/raw_capture.py build-dev-bench/bin/_internal/
