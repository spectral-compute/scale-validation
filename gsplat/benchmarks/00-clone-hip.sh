#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# AMD's HIP port of gsplat.
do_clone gsplat https://github.com/ROCm/gsplat.git "$(get_version gsplat-rocm)"
