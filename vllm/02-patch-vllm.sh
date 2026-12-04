#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Upstream's way to build against an existing torch: drop the torch pins.
cd vllm
python3 tools/use_existing_torch.py

# SCALE gap: amd-compute-capability. SCALE reports compute capability 8.x on gfx90a, gfx942 and gfx950, so the CUDA
# branch of vllm's gate for the OAI Triton MoE refuses them and gpt-oss runs Marlin. The patch admits the gfx targets
# the ROCm branch admits, read from Triton's target; NVIDIA GPUs keep their rule. Only where vllm has this gate as the
# patch expects it. This step goes away when SCALE handles this itself.
MOE_GATE=vllm/model_executor/layers/fused_moe/experts/gpt_oss_triton_kernels_moe.py
if grep -qsF 'return cap is not None and (9, 0) <= (cap.major, cap.minor) < (13, 0)' "${MOE_GATE}"; then
    patch -p1 <"${SCRIPT_DIR}/moe-triton-gate.patch"
    grep -q '_is_amd_target_for_triton_moe' "${MOE_GATE}"
fi
