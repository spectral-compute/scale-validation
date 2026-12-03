"""SGLang kernel tests that can't pass under SCALE for reasons that aren't
SCALE bugs: limits of the GPU, NVIDIA-only packages, and tests that expect
details of NVIDIA's stack. SCALE bugs stay failing, so they keep showing up.

Used two ways, only when SCALE_ENV is set:
- 01-patch.sh runs ``python3 scale_skips.py <sglang test dir>`` to mark the
  whole files in FILES as disabled in their register_cuda_ci() calls, which
  run_suite.py then lists as skipped with the reason.
- 06-test-kernels.sh loads it as a pytest plugin (PYTEST_PLUGINS), which
  skips the individual tests in TESTS. A key without parameters skips every
  parametrisation.
"""

import ast
import os
import sys
from pathlib import Path

OPS = "registered/kernels/ops/"
CUTE = "NVIDIA-only: CuTe DSL"
NO_CUDNN = (
    "torch has no cuDNN here, so conv2d adds the bias before rounding; the "
    "fusion assumes cuDNN's round-then-add, so its self-check falls back"
)
LDS = "Triton kernel needs more than gfx1201's 64 KiB of shared memory"
OOM = (
    "The large cases need more than the 16 GB of an RX 9070 XT and leave "
    "the smaller ones that follow short of memory"
)
BF16_TOL = "Tolerance finer than one bf16 ulp at this magnitude"

FILES = {
    OPS + "attention/test_flash_attention_4.py": f"{CUTE} (quack)",
    OPS + "attention/test_flash_attention_4_sm120.py": f"{CUTE} (quack)",
    OPS + "attention/test_cutedsl_gdn.py": CUTE,
    OPS + "attention/test_dsa_metadata_replay.py": "NVIDIA-only: deep_gemm",
    # unittest-style files, which the pytest plugin can't reach.
    OPS + "attention/test_vision_rope.py": (
        "The fused kernel needs compute capability >= 9.0 and the test "
        "doesn't skip below it"
    ),
    OPS + "attention/test_gdn_decode_fused_proj_conv.py": (
        f"{BF16_TOL} (test_out_of_range_state_slots_are_safely_masked: "
        "atol 0.02 at values in [4, 8)); the file's other 4 tests pass"
    ),
    OPS + "diffusion/test_sana_wm_conv_post.py": (
        f"{NO_CUDNN} (test_native_convolution_and_depthwise_bias_rounding); "
        "the file's other 4 tests pass"
    ),
}

TESTS = {
    OPS + "attention/test_inkling_attn_prologue_tau.py::"
    "test_rel_logits_proj_prescale_tau": f"{CUTE} (quack)",
    OPS + "attention/test_inkling_attn_prologue_tau.py::"
    "test_rel_logits_proj_strided_dispatch": f"{CUTE} (quack)",
    OPS + "attention/test_inkling_attn_prologue_tau.py::"
    "test_rel_logits_proj_dispatch_fallbacks": f"{CUTE} (quack)",
    **{
        OPS + "diffusion/test_norm.py::" + name: CUTE
        for name in (
            "test_cutedsl_norm_scale_shift_shapes",
            "test_cutedsl_norm_scale_shift_mixed_operand_dtypes",
            "test_cutedsl_norm_scale_shift_affine_modes",
            "test_cutedsl_norm_scale_shift_index_modes",
            "test_cutedsl_scale_residual_gate_index_modes",
        )
    },
    OPS + "attention/test_fused_norm_gate_strided.py::"
    "test_strided_gate_launches_no_copy": (
        "Uses torch's legacy CUDA profiler, which SCALE's torch lacks"
    ),
    OPS + "attention/test_minimax_sparse_decode_paged_tile.py::"
    "test_paged_tile_matches_slot_gather": LDS,
    OPS + "attention/test_minimax_sparse_decode_paged_tile.py::"
    "test_hisparse_slots_override_paged_tile": LDS,
    OPS + "attention/test_kda_fused_decode.py::"
    "test_kda_fused_decode_matches_unfused_chain": (
        "The 4-stage kernel needs about 69 KB of shared memory; gfx1201 has "
        "64 KiB"
    ),
    OPS + "diffusion/test_model_fast_paths.py::"
    "test_packed_sdpa_preserves_training_dropout_and_missing_api_fallbacks": (
        "torch's SDPA backward needs 72 KiB of shared memory; gfx1201 has "
        "64 KiB"
    ),
    OPS + "moe/test_moe_preprocess.py::"
    "test_grouped_gemm_small_config_matches": LDS,
    OPS + "moe/test_post_reorder_deepgemm.py::test_post_reorder_deepgemm": OOM,
    OPS + "layernorm/test_grouped_gemma_rmsnorm.py::"
    "test_grouped_gemma_rmsnorm_correctness[1e-06-1024-2048-1024-dtype0]": (
        f"{BF16_TOL} (1 element, 1 ulp, against 0.005)"
    ),
}


def _reason(item):
    path = Path(item.path).as_posix()
    for name in (item.name, getattr(item, "originalname", item.name)):
        for key, reason in TESTS.items():
            if f"{path}::{name}".endswith("/" + key):
                return reason
    return None


def pytest_collection_modifyitems(config, items):
    if not os.environ.get("SCALE_ENV"):
        return
    import pytest

    for item in items:
        reason = _reason(item)
        if reason:
            item.add_marker(pytest.mark.skip(reason=f"SCALE: {reason}"))


def disable_files(test_dir):
    """Add disabled="..." to each register_cuda_ci() call in FILES."""
    for rel, reason in FILES.items():
        path = Path(test_dir) / rel
        src = path.read_text()
        calls = [
            node
            for node in ast.walk(ast.parse(src))
            if isinstance(node, ast.Call)
            and getattr(node.func, "id", None) == "register_cuda_ci"
        ]
        if not calls:
            sys.exit(f"{path}: no register_cuda_ci() call")
        lines = src.splitlines(keepends=True)
        # Insert after each call's "(", last first so offsets stay valid.
        for call in sorted(calls, key=lambda c: (c.lineno, c.col_offset))[::-1]:
            line = lines[call.lineno - 1]
            at = line.index("(", call.col_offset) + 1
            arg = f"disabled={('SCALE: ' + reason)!r},"
            if line[at:].strip():
                arg += " "
            lines[call.lineno - 1] = line[:at] + arg + line[at:]
        path.write_text("".join(lines))


if __name__ == "__main__":
    disable_files(sys.argv[1])
