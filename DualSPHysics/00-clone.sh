#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone DualSPHysics https://github.com/DualSPHysics/DualSPHysics.git "$(get_version DualSPHysics)"
