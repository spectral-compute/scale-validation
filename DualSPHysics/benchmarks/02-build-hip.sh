#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# Only the GPU build: see ../02-build.sh for why it's done this way.
unset MAKEFLAGS
cd DualSPHysics/src/source

# Upstream's Makefile with HIP's runtime. C++14: C++17's std::byte clashes with DualSPHysics's byte.
# shellcheck disable=2016 # Make variables.
sed -e 's|-I$(DIRTOOLKIT)/include|-I$(DIRTOOLKIT)/include -D__HIP_PLATFORM_AMD__|' \
    -e '/^ *CCFLAGS=/s|-std=c++0x|-std=c++14|' \
    -e 's|-L$(DIRTOOLKIT)/lib64 -lcudart_static|-L$(DIRTOOLKIT)/lib -Wl,-rpath,$(DIRTOOLKIT)/lib -lamdhip64|' \
    Makefile >Makefile.hip

make -f Makefile.hip compile_libs
make -f Makefile.hip -j"$(nproc)" \
    DIRTOOLKIT="${ROCM_PATH}" \
    NCC="${ROCM_PATH}/bin/hipcc" \
    NCCFLAGS="-c -fPIC -x hip --offload-arch=${TEST_GPU_ARCH} -O3 -ffast-math -D_WITHMR -D_WITHGPU"

ls -l ../../bin/linux/DualSPHysics5.4_linux64
