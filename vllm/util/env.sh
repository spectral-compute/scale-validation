# Source from the test workdir.

source .venv/bin/activate

export VLLM_TARGET_DEVICE=cuda
export TORCH_CUDA_ARCH_LIST="${CUDAARCHS:0:-1}.${CUDAARCHS: -1}"
# These compile jobs need several GiB of memory each, so one per CPU can run a large machine out of memory.
export MAX_JOBS="$(($(nproc) < 16 ? $(nproc) : 16))"

export PYTHONUNBUFFERED=1
