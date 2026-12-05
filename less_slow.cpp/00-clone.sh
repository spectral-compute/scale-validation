#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone less_slow.cpp https://github.com/ashvardanian/less_slow.cpp.git "$(get_version less_slow.cpp)"
