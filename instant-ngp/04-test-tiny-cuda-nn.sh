#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# tiny-cuda-nn's own tests, at the version instant-ngp bundles: they compare JIT-fused against
# unfused networks/encodings/losses, and FullyFusedMLP against CutlassMLP.
TCNN=instant-ngp/dependencies/tiny-cuda-nn
cmake -S "${TCNN}" -B tcnn-build -DCMAKE_BUILD_TYPE=RelWithDebInfo -DTCNN_BUILD_TESTS=ON \
    -DTCNN_BUILD_EXAMPLES=OFF -DTCNN_BUILD_BENCHMARK=OFF
cmake --build tcnn-build -j"$(nproc)"
ctest --test-dir tcnn-build --output-on-failure
