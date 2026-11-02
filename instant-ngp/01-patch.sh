#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# The bundled CUTLASS (2.9) default-constructs PredicatedTileAccessIteratorParams from an uninitialised
# descriptor and branches on it. Clang (which SCALE uses for host code) treats that as unreachable,
# and deletes every GEMM's launch. Fixed in later CUTLASS versions, which tiny-cuda-nn has since
# moved to.
git -C instant-ngp/dependencies/tiny-cuda-nn/dependencies/cutlass apply "${SCRIPT_DIR}/cutlass-desc-uninit.patch"
