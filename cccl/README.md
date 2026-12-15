# CCCL

[CCCL](https://github.com/NVIDIA/cccl) (CUDA Core Compute Libraries) is NVIDIA's home for libcu++, CUB and Thrust, plus the experimental cudax and the CCCL C libraries. Thrust and CUB are no longer developed in their own repos. The old standalone `thrust` project (frozen at its last pre-CCCL commit) is kept alongside this one: it predates CCCL's clang-oriented code paths and exercises quirks of older Thrust/CUB that SCALE still has to support.

The pinned version is in `versions.txt` (`cccl`).

## What runs

Each component is configured from CCCL's own CMake preset (the ones its CI uses, in `CMakePresets.json`) into `cccl/build/<preset>`, and built and tested as its own `check`, so one component failing doesn't hide the others. The tests run serially, as CCCL's CI does (`CTEST_PARALLEL_LEVEL=1`), because the GPU tests assume they have the device to themselves.

| Preset | What's tested |
|---|---|
| `libcudacxx` | libcu++: its ctest tests (including the gdb/lldb pretty-printer tests), and the lit suite of ~3,750 small programs, each compiled and run |
| `libcudacxx-nvrtc` | The same lit suite, compiled at runtime with NVRTC instead of nvcc |
| `cub` | CUB, with all four launch modes (no launcher, host, device and graph launch) |
| `thrust` | Thrust, with the CUDA backend and the CPU (cpp, OpenMP and TBB) backends |
| `cudax` | The experimental cudax library, including CUDASTF |
| `cccl-c-parallel` | The CCCL C parallel library, which JIT-compiles CUB algorithms at runtime with NVRTC and nvJitLink |
| `cccl-c-stf` | The CCCL C CUDASTF library |
| `nvbench-helper` | The helpers the benchmarks use |
| `packaging` | CCCL's install, CMake package and examples |

## What's left out, and why

This suite validates SCALE, so test suites that need NVIDIA tooling or libraries SCALE doesn't provide are left out, on NVIDIA runs too. SCALE provides NVRTC, so the suites that use it are in. Its nvJitLink is only a stub so far, but `cccl-c-parallel` is kept in for when it's implemented.

| Left out | Why |
|---|---|
| `cccl-c-parallel-v2` | It JIT-compiles with its own LLVM build (fetched and built from source) to PTX, then links it with NVIDIA's nvPTXCompiler and nvFatbin, which SCALE doesn't provide. The v1 library (`cccl-c-parallel`), which uses NVRTC instead, is tested. |
| Python (`cuda.cccl`) | It compiles user-defined operators with numba-cuda, which needs NVIDIA's libNVVM (SCALE ships only libdevice), and most of its tests use CuPy. |
| cudax's NCCL and cuFile support | SCALE doesn't provide NCCL or cuFile. The cuFile and `stf.stress` tests are also skipped by CCCL's own cudax test preset. |
| `libcudacxx-codegen` | A host-only generator for libcu++'s atomics header, checked against the copy in the repo. It doesn't use the CUDA compiler or a GPU. |
| libcu++'s `atomic_codegen` and `simd_codegen` tests (SCALE only) | They check the PTX and SASS nvcc emits, using `cuobjdump`, which SCALE doesn't have (and AMD GPUs don't run SASS). They're only built when LLVM's FileCheck is installed. |
| `cub-benchmark`, `cub-tune`, `benchmark` | Benchmarking, not testing: see below. |
| `install*`, `all-dev*`, `all-tidy` | Packaging, developer convenience and clang-tidy presets that cover the same tests as the ones above. |

Each library is tested at its default (newest) C++ standard only. CCCL's CI also tests C++17 (the `*-cpp17` presets). Those would need nothing more than another configure of the same presets, but they'd roughly double the time a run takes, so they're not enabled.

Under SCALE, a few build settings differ:

- CCCL's developer builds require the C++ compiler to match nvcc's host compiler, which for SCALE is its own clang, so that's used for C and C++ too.
- `-Werror` is off (`CCCL_ENABLE_WERROR=OFF`), since clang-only warnings would otherwise fail the build. Real errors still fail it.
- NVBench's CUPTI support is off, since SCALE has no CUPTI. NVBench only uses it for optional hardware counters, so timings are unaffected.

## Status under SCALE

The build fails, on SCALE API gaps (so the project has `.build-fails`). As of SCALE master in December 2026, every preset except `packaging` fails, all at compile time:

| Gap | Blocks |
|---|---|
| `cuGraphAddKernelNode`, `cuLibraryGetManaged`, `cuMemcpyBatchAsync` | Every translation unit including libcu++'s `cuda/__driver/driver_api.h`: all of libcu++, CUB and Thrust's tests |
| Conditional graph nodes: `cudaGraphConditionalHandle`, `CUgraphConditionalNodeType`, `CU_GRAPH_COND_TYPE_IF`, and the `conditional` member of `CUgraphNodeParams` | Most of cudax and `cccl-c-stf` |
| `cudaOccError` (`cuda_occupancy.h`) | cudax CUDASTF |
| `isspacep.param` in inline PTX | libcu++'s `cuda/__memory/address_space.h`, in libcu++, CUB and cudax |
| `CU_MEM_LOCATION_TYPE_NONE` | libcu++'s managed memory pool, and the `c2h` test helper |
| CUDA 12.2/12.3 `PFN_` typedefs: `PFN_cuGraphAddNode_v12020`, `PFN_cuGraphAddDependencies_v12030`, `PFN_cuGraphConditionalHandleCreate_v12030` | cudax's driver wrappers |
| nvJitLink (`nvJitLinkHandle`, `nvJitLinkResult` and `nvJitLinkInputType` aren't declared; the library is a stub) | `cccl-c-parallel` |

Because the build fails, `test.sh` stops before the tests. Run by hand, most of the NVRTC lit suite (which compiles its own tests) fails to compile. SCALE's NVRTC doesn't define `__NV_BUILTIN_INITIALIZER_LIST`, which libcu++ requires under NVRTC, and it does define `__linux__`, so the tests' support headers include `<features.h>`, which NVRTC can't see. In a sample (`std/utilities/utility`), 66 of 78 tests fail on these.

## Known failures

Tests known to fail under SCALE go in `known-failures/<name>.txt`, one ctest (or lit) regex per line, where `<name>` is the preset, or `<preset>-lit` for a lit suite. They're skipped only under SCALE, so NVIDIA runs still run everything.

The NVRTC lit suite's complex division tests hang the GPU under SCALE until a reboot, so they're listed in `known-failures/libcudacxx-nvrtc-lit.txt` and must stay there until that's fixed.

## How long it takes

On a 512-CPU machine with an RTX 5090 (NVIDIA CUDA 13.2), a full run takes about 2 hours 45 minutes. The build takes about 28 minutes, and the tests about 2 hours 15 minutes: thrust and CUB 35 minutes each, the libcu++ lit suite 25 minutes, and its NVRTC version 16 minutes. The build is capped at one job per 4 GB of available memory, since some test translation units need several GB each. Machines with fewer cores will take a lot longer to build.

## Benchmarks

`benchmarks/` runs CCCL's NVBench benchmarks (the `benchmark` preset) through `benchmark.py`; `test.sh` doesn't run them.

```bash
./benchmark.py ~/cuda_tests /opt/scale gfx1100 cccl -d 0
```

`CCCL_BENCH_FILTER` (a regex on the benchmark name) picks which benchmarks run, and `CCCL_BENCH_ARGS` adds NVBench arguments. There are hundreds of benchmarks, each with many parameter combinations, so a full run takes a long time. CCCL has no HIP build (rocPRIM, hipCUB and rocThrust are separate projects), so there's no HIP baseline.

## Debuggers

The gdb/lldb pretty-printer tests have a 60 second timeout. On Ubuntu, `DEBUGINFOD_URLS` makes the debuggers fetch symbols for every library over the network, which can take longer than that, so `common.bash` unsets it.
