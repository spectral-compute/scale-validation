#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Upstream's Makefiles pass $(MAKEFLAGS) to the MoorDynPlus sub-make as arguments, so single-letter
# flags (the driver's "-O -k", or the "w" that -C adds) become targets: build from inside the
# directory, with no MAKEFLAGS.
unset MAKEFLAGS
cd DualSPHysics/src/source

# The Makefiles build in-place and delete their objects afterwards. The MoorDynPlus sub-make compiles
# some of the main build's sources to the same object files, so it must finish before the main
# build starts, and the GPU and CPU builds can't run concurrently. The CPU build is the reference
# that the GPU results are checked against.
make -f Makefile_cpu compile_libs
make -f Makefile_cpu -j"$(nproc)"

# GENCODE and DIRTOOLKIT replace upstream's hardcoded arch list and toolkit path.
gencode="$(cuda_gencode_flags)"
GPU_ARGS=(GENCODE="${gencode}" DIRTOOLKIT="${CUDA_PATH}")
make "${GPU_ARGS[@]}" compile_libs
make "${GPU_ARGS[@]}" -j"$(nproc)"

ls -l ../../bin/linux/DualSPHysics5.4{,CPU}_linux64
