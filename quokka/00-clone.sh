#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone quokka https://github.com/quokka-astro/quokka.git "$(get_version quokka)"

# AMReX drops SM 10.0+ from CMAKE_CUDA_ARCHITECTURES, and with nothing left builds for a list of older ones.
sed -i '/^function (set_cuda_architectures/a set(AMREX_CUDA_ARCHS ${CMAKE_CUDA_ARCHITECTURES} CACHE INTERNAL "")\nreturn()' quokka/extern/amrex/Tools/CMake/AMReXUtils.cmake
