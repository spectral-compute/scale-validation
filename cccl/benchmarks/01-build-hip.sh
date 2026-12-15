#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# CCCL is CUDA-only. Its ROCm counterparts (rocPRIM, hipCUB, rocThrust) are
# separate projects with their own benchmarks.
log "CCCL has no HIP build; benchmark it with scale or nvcc."
exit 1
