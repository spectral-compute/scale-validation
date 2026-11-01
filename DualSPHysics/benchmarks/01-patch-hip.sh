#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# The native HIP baseline: upstream's patch, then hipify the sources in place.
"${SCRIPT_DIR}/../01-patch.sh"

cd DualSPHysics/src/source
grep -l 'cuda\|__global__\|thrust\|cub::' ./*.cu ./*.cpp ./*.h |
    xargs -P "$(nproc)" -n 1 "${ROCM_PATH}/bin/hipify-perl" -inplace

# hipify-perl empties some files it can't handle (none of which need it): restore them.
find . -maxdepth 1 -empty -name '*.*' -exec git checkout -q {} \;

# It also prepends hip_runtime.h to most files, including ones g++ builds without HIP's include path:
# keep only the includes it converted in place.
sed -i '1{/^#include "hip\/hip_runtime.h"\r\?$/d}' ./*.h ./*.cpp
sed -i 's|<cuda_runtime_api.h>|<hip/hip_runtime_api.h>|' ./*.h ./*.cpp
