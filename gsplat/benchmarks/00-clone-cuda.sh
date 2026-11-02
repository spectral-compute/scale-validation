#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# The release ROCm/gsplat (the HIP baseline) is a port of.
do_clone gsplat https://github.com/nerfstudio-project/gsplat.git "$(get_version gsplat-release)"
