#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone gsplat https://github.com/nerfstudio-project/gsplat.git "$(get_version gsplat)"
