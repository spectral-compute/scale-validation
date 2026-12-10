#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Upstream sets CMAKE_CUDA_ARCHITECTURES to a fixed list after project(), overriding the
# architecture we ask for.
git -C CUDA_Monte_Carlo_Options_Pricing apply "${SCRIPT_DIR}/cuda-archs.patch"

# benchmark_all_options spends most of its time on single-threaded CPU reference rows, which don't
# depend on the CUDA toolchain. Add a --gpu-only flag for the benchmark script.
git -C CUDA_Monte_Carlo_Options_Pricing apply "${SCRIPT_DIR}/benchmark-gpu-only.patch"
