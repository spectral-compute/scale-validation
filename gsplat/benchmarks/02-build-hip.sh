#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

source .venv/bin/activate

# Upstream's install guide installs GLM into ~/.local, which setup.py searches. Keep it in the workdir.
GLM_PREFIX="$(realpath .)/glm"
cmake -DGLM_BUILD_TESTS=OFF -DBUILD_SHARED_LIBS=OFF -DCMAKE_INSTALL_PREFIX="${GLM_PREFIX}" \
    -S gsplat/gsplat/cuda/csrc/third_party/glm -B glm-build
cmake --build glm-build --target install
export CPATH="${GLM_PREFIX}/include"

# setup.py takes the first architecture rocminfo lists.
sed -Ee 's|^        gpu_arch = get_rocm_arch\(\)$|        gpu_arch = os.environ["TEST_GPU_ARCH"]|' -i gsplat/setup.py
grep -q 'os.environ\["TEST_GPU_ARCH"\]' gsplat/setup.py

python -m pip install -v --no-build-isolation ./gsplat
