#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Upstream bugs, also on NVIDIA (upstream's CI doesn't run the GPU tests):
# - gpu-tests: test discovery assumes that a GPU build without cuQuantum fails results requesting
#   cuStateVec (the controller throws) and supports the tensor_network method (it needs
#   cuTensorNet); a Sampler test passes the test-only "GPU_batch" device to Aer.
# - peer-copy-size: without peer access between GPUs, chunk copies pass an element count to
#   cudaMemcpyPeerAsync instead of a byte count: multi-chunk simulations over several GPUs are wrong.
# - branch-copy-sync: copying a state into a new shot branch is a cudaMemcpyAsync on the new
#   branch's stream, unordered with the source's stream (each is cudaStreamNonBlocking).
for p in gpu-tests peer-copy-size branch-copy-sync; do
    git -C qiskit-aer apply "${SCRIPT_DIR}/${p}.patch"
done
