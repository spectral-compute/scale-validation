#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Libstdc++ has become more strict about includes.
while read -r F; do
    sed '1s/^/#include <utility>\n/' -i "${F}"
done < <(grep 'std::exchange' quda/ -rn | sed -E 's/:.*//' | sort -u)

# QUDA builds its library for QUDA_GPU_ARCH alone: build it for SCALE_CUDA_ARCHITECTURES
# (every arch in CUDAARCHS) instead, when that's set.
# shellcheck disable=SC2016
sed -i 's|^set_target_properties(quda PROPERTIES CUDA_ARCHITECTURES ${CMAKE_CUDA_ARCHITECTURES})$|if(SCALE_CUDA_ARCHITECTURES)\n  set(CMAKE_CUDA_ARCHITECTURES "${SCALE_CUDA_ARCHITECTURES}")\nendif()\nset_target_properties(quda PROPERTIES CUDA_ARCHITECTURES "${CMAKE_CUDA_ARCHITECTURES}")|' \
    quda/lib/targets/cuda/target_cuda.cmake
grep -q SCALE_CUDA_ARCHITECTURES quda/lib/targets/cuda/target_cuda.cmake
