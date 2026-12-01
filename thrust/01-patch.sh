#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# The tests compile with -Werror. Under SCALE, clang warns about things NVCC's -Wall -Wextra doesn't.
# Under NVIDIA's nvcc, newer host compilers and CUDA headers than thrust 2.2 was written for warn too
# (e.g. CUDA 13's deprecated double4/longlong4, GCC's -Wattributes on anonymous-namespace types).
sed -E '/-Werror/d' -i "thrust/cmake/ThrustBuildCompilerTargets.cmake"

# The rest doesn't apply to non clang-y nvcc. When targeting NVIDIA, CUDA_PATH is NVIDIA's toolkit,
# but the nvcc in PATH (which the build uses) is SCALE's.
if ! nvcc --version | grep clang; then
    exit 0
fi

# Disable all warnings. They're verrryy spammy, and we'll be manually debugging any failures anyway!
sed -E 's/-Wno-unused-function/-w/' -i "thrust/cmake/ThrustBuildCompilerTargets.cmake"

# Make cub's debug logs a bit more compact
(cd thrust && git -C dependencies/cub apply "${SCRIPT_DIR}/cub-InlineDebug.patch")
