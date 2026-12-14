#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# WarpX's HIP backend, built with SCALE's HIP front-end (shoulder/) rather than its CUDA one. AMReX and PICSAR are
# cloned at pinned refs instead of being fetched by WarpX's CMake.
do_clone warpx https://github.com/BLAST-WarpX/warpx.git "$(get_version WarpX)"
do_clone amrex https://github.com/AMReX-Codes/amrex.git "$(get_version WarpX-amrex)"
do_clone picsar https://github.com/ECP-WarpX/picsar.git "$(get_version WarpX-picsar)"
