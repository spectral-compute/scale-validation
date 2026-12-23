#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

source "$(dirname "$0")"/../util/pytorch-venv.sh
source .venv/bin/activate

pytorch_constraints constraints.txt

# torch.utils.cpp_extension otherwise asks the GPU for its architecture, and there's none when CI
# builds.
if ((${#CUDAARCHS} == 2)); then
    TORCH_CUDA_ARCH_LIST="${CUDAARCHS:0:1}.${CUDAARCHS:1:1}"
else
    TORCH_CUDA_ARCH_LIST="${CUDAARCHS:0:2}.${CUDAARCHS:2:1}"
fi
export TORCH_CUDA_ARCH_LIST

# Upstream's aot-test-release CI job: an ahead-of-time wheel build with the pytest.ini settings.
export GSPLAT_DISABLE_JIT=1
export BUILD_CAMERA_WRAPPERS=1
# Without this, ninja starts a job per CPU. See pytorch/util/build-env.sh.
export MAX_JOBS="$(($(nproc) < 64 ? $(nproc) : 64))"
export NUM_CHANNELS="1,3,4,6,8,21,23,24,32,128"
pip install -c constraints.txt ninja
pip wheel -c constraints.txt -v --no-build-isolation --no-deps --wheel-dir dist ./gsplat
pip install -c constraints.txt dist/gsplat-*.whl

# The [dev] extra's test dependencies, without the linters and packaging tools. Without cupy, torchpq
# and PLAS too: cupy's wheels hold NVIDIA binaries, and only test_png_compression wants them.
pip install -c constraints.txt pytest pytest-check pytest-env Pillow tqdm \
    "typeguard>=2.13.3" "pyyaml>=6.0.1" "imageio>=2.37.2" scipy "nerfacc>=0.5.3"
