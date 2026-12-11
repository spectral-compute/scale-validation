#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Upstream sets CUDA_ARCHITECTURES OFF on flip-cuda, so CMAKE_CUDA_ARCHITECTURES is ignored.
gencode="$(cuda_gencode_flags)"

args=(
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_CUDA_FLAGS="${gencode}"

    -DFLIP_ENABLE_CUDA=ON
)

cmake \
    "${args[@]}" \
    -B"build" \
    "nvflip/src"

make -O -C "build" -j"$(nproc)"
