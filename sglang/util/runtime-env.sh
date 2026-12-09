# Runtime settings shared by SGLang's tests and benchmarks. Source from the
# test workdir.

# FlashInfer loads libcudart.so.12 from CUDA_LIB_PATH (default /usr/local/cuda's)
# into every process, globally, whenever the file exists. Under SCALE that puts
# NVIDIA's runtime beside SCALE's, and SGLang's custom all-reduce then calls
# NVIDIA's. SCALE's lib directory has no libcudart.so.12, so nothing is loaded.
if [[ -n "${SCALE_ENV:-}" ]]; then
    export CUDA_LIB_PATH="${CUDA_HOME}/lib"
fi

# The NCCL that torch was built against (see 02-build-pytorch.sh).
if [[ -n "${SGLANG_NCCL_HOME:-}" ]]; then
    export LD_LIBRARY_PATH="${SGLANG_NCCL_HOME}/lib:${LD_LIBRARY_PATH-}"
fi
