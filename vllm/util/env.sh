# Source from the test workdir.

source .venv/bin/activate

export VLLM_TARGET_DEVICE=cuda
TORCH_CUDA_ARCH_LIST="$(cuda_compute_capabilities)"
export TORCH_CUDA_ARCH_LIST
export MAX_JOBS="$(nproc)"

export PYTHONUNBUFFERED=1
