#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone gunrock https://github.com/gunrock/gunrock.git "$(get_version gunrock)"

# Gunrock's CMake fetches these two from their main branches, so pin them here.
do_clone cccl https://github.com/NVIDIA/cccl.git "$(get_version cccl)"
do_clone cmake-modules https://github.com/rpavlik/cmake-modules.git "$(get_version gunrock-cmake-modules)"
