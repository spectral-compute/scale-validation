"""Time gsplat's rasterization forward and backward passes, as upstream's profiling/main.py does,
with degree-3 spherical harmonics as the example trainers use.

Takes the gsplat source tree (for assets/test_garden.npz). Prints CSV:
case,packed,scene_grid,gaussians,fwd_ms,bwd_ms (mean time per call, best of several rounds).
"""

import sys

import torch

from gsplat import rasterization, rasterization_2dgs
from gsplat._helper import load_test_data

WIDTH, HEIGHT = 1920, 1080
SCENE_GRIDS = [1, 5, 15]
SH_DEGREE = 3
ROUNDS = 5
REPEATS = 10


def time_ms(fn):
    for _ in range(3):
        fn()
    torch.cuda.synchronize()
    best = float("inf")
    for _ in range(ROUNDS):
        start = torch.cuda.Event(enable_timing=True)
        end = torch.cuda.Event(enable_timing=True)
        start.record()
        for _ in range(REPEATS):
            fn()
        end.record()
        end.synchronize()
        best = min(best, start.elapsed_time(end) / REPEATS)
    return best


def run(case, fn, params, packed, scene_grid, viewmats, Ks, **kwargs):
    def forward():
        return fn(*params, viewmats, Ks, WIDTH, HEIGHT, packed=packed, near_plane=0.01,
                  radius_clip=3.0, sh_degree=SH_DEGREE, **kwargs)

    loss = forward()[0].sum()

    def backward():
        loss.backward(retain_graph=True)
        for p in params:
            p.grad = None

    fwd = time_ms(forward)
    bwd = time_ms(backward)
    print(f"{case},{packed},{scene_grid},{params[0].shape[0]},{fwd:.3f},{bwd:.3f}")
    sys.stdout.flush()


def main():
    data_path = sys.argv[1] + "/assets/test_garden.npz"
    print("case,packed,scene_grid,gaussians,fwd_ms,bwd_ms")
    for scene_grid in SCENE_GRIDS:
        torch.manual_seed(0)
        means, quats, scales, opacities, _, viewmats, Ks, width, height = load_test_data(
            data_path=data_path, device="cuda", scene_grid=scene_grid)
        colors = torch.rand((means.shape[0], (SH_DEGREE + 1) ** 2, 3), device="cuda")
        viewmats, Ks = viewmats[:1].contiguous(), Ks[:1].clone()
        Ks[..., 0, :] *= WIDTH / width
        Ks[..., 1, :] *= HEIGHT / height
        params = [means, quats, scales, opacities, colors]
        for p in params:
            p.requires_grad = True
        for packed in (False, True):
            run("3dgs", rasterization, params, packed, scene_grid, viewmats, Ks,
                far_plane=100.0)
        # rasterization_2dgs's packed mode can't take SH colours in gsplat 1.5.3.
        run("2dgs", rasterization_2dgs, params, False, scene_grid, viewmats, Ks)
        del params
        torch.cuda.empty_cache()


if __name__ == "__main__":
    main()
