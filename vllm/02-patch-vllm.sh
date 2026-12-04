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

# SCALE gap: amd-moe-launch. On SCALE vllm is a CUDA build, so it installs upstream Triton's triton_kernels, whose AMD
# launch settings for the MXFP4 MoE matmul (gpt-oss) are untuned: block_m 32 tiles that are mostly padding at a few
# tokens per expert, and 8 warps. ROCm's vllm installs ROCm's tuned triton_kernels instead. The patch gives the
# upstream copy ROCm's tiles and warps when vllm's build fetches it; only the AMD settings change. Only where vllm
# fetches the version the patch is for. This step goes away when SCALE's vllm gets tuned settings another way.
TK_FETCH=cmake/external_projects/triton_kernels.cmake
if grep -qsF 'set(TRITON_KERNELS_TAG "v3.5.1")' "${TK_FETCH}" && ! grep -qsF PATCH_COMMAND "${TK_FETCH}"; then
    cp "${SCRIPT_DIR}/triton-kernels-amd-launch.patch" cmake/external_projects/
    patch -p1 <"${SCRIPT_DIR}/triton-kernels-fetch.patch"
    grep -q 'triton-kernels-amd-launch.patch' "${TK_FETCH}"
fi

# SCALE gap: amd-platform. On SCALE vllm runs on its CUDA platform, so the MXFP4 MoE's sizes are rounded as for NVIDIA
# GPUs: gpt-oss keeps its hidden and intermediate size of 2880. gfx950's MXFP4 scale layout needs ROCm's round-up to
# 256 (gpt-oss doesn't load there without it), and on gfx90a and gfx942 the MoE matmul masks its loads. The patch
# rounds as the ROCm branch does where the OAI Triton MoE compiles for an AMD GPU (Triton's target, as the gate above
# reads it). Only where vllm rounds as the patch expects it, after moe-triton-gate.patch. This step goes away when
# SCALE handles this itself.
MXFP4_ORACLE=vllm/model_executor/layers/fused_moe/oracle/mxfp4.py
if grep -qsF 'backend == Mxfp4MoeBackend.TRITON_UNFUSED and get_cdna_version() != 4' "${MXFP4_ORACLE}" &&
    grep -qsF _is_amd_target_for_triton_moe "${MOE_GATE}"; then
    patch -p1 <"${SCRIPT_DIR}/moe-mxfp4-round-up.patch"
    grep -q _triton_moe_amd_arch "${MXFP4_ORACLE}"
fi
