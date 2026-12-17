#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Copied from their mk/config-default.mk but need a few overriding
# options to stop a few build errors
cat <<-EOF >RabbitCT/config.mk
TOOLCHAIN = NVCC
ENABLE_CUDA = true
CPPFLAGS =
SIMD = AVX512

OPTIONS +=  -DARRAY_ALIGNMENT=64
OPTIONS +=  -DSIMD_NAME=\"\$(SIMD)\"
OPTIONS +=  -DMAX_NUM_THREADS=32

ifeq (\$(SIMD), SSE)
OPTIONS +=  -DVECTORSIZE=4
endif
ifeq (\$(SIMD), AVX)
OPTIONS +=  -DVECTORSIZE=8
endif
ifeq (\$(SIMD), AVX512)
OPTIONS +=  -DVECTORSIZE=16
endif
ifeq (\$(SIMD), NEON)
OPTIONS +=  -DVECTORSIZE=4
endif
EOF

make -C RabbitCT info

# The NVCC toolchain passes no arch, so give every one through NVCCFLAGS (the .cu rule's own
# flags, otherwise just -std=c++17).
gencode="$(cuda_gencode_flags)"
make -C RabbitCT -j"$(nproc)" CFLAGS="-O3 -g" NVCCFLAGS="-std=c++17 ${gencode}"
