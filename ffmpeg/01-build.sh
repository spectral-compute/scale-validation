#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

INSTALL_PREFIX="$(pwd)/install"

# Install nv-codec-headers so FFmpeg can find NVENC/NVDEC/CUVID.
make -C nv-codec-headers PREFIX="${INSTALL_PREFIX}" install

export PKG_CONFIG_PATH="${INSTALL_PREFIX}/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"

# FFmpeg compiles each kernel to one PTX file (-ptx), which nvcc only allows for one arch.
# PTX for the oldest is JIT-compiled for the rest.
oldest="$(cuda_oldest_arch)"
gencode="$(CUDAARCHS="${oldest}" cuda_gencode_flags)"

# Configure with CUDA/NVENC/NVDEC support.
(cd ffmpeg &&
    ./configure \
        --prefix="${INSTALL_PREFIX}" \
        --enable-nonfree \
        --disable-x86asm \
        --enable-filter=scale_cuda \
        --enable-cuda-nvcc \
        --nvccflags="${gencode} -O2")

make -O -C ffmpeg -j"$(nproc)"
make -O -C ffmpeg -j"$(nproc)" install
