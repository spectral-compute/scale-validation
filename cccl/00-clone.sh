#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone cccl https://github.com/NVIDIA/cccl.git "$(get_version cccl)"
