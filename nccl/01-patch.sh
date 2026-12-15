#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Work around SCALE bugs that break NCCL's build or its collectives; each
# patch says which.
for patch in "${SCRIPT_DIR}"/patches/*.patch; do
    # NVIDIA targets use NVIDIA's cuda_fp8.hpp, which has the host conversion.
    if [[ "${patch}" == */03-host-fp8-conversion.patch &&
        "${TEST_GPU_ARCH}" != gfx* ]]; then
        continue
    fi
    git -C nccl apply "${patch}"
done
