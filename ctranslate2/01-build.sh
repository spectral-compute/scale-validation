#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

args=(
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5
    -DWITH_CUDA=ON
    -DWITH_MKL=OFF
    -DOPENMP_RUNTIME=COMP
    -DBUILD_TESTS=ON
)

cmake \
    "${args[@]}" \
    -B"build" \
    "ctranslate2"

make -O -C "build" -j"$(nproc)"
