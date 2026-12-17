#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

INSTALL_PREFIX="$(pwd)/install"

# Install nv-codec-headers so FFmpeg can find NVENC/NVDEC/CUVID.
make -C nv-codec-headers PREFIX="${INSTALL_PREFIX}" install

export PKG_CONFIG_PATH="${INSTALL_PREFIX}/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"

# FFmpeg compiles each kernel with -ptx, embeds the file, and loads it with cuModuleLoadData.
if [[ -n "${SCALE_ENV:-}" && "${TEST_GPU_ARCH}" == gfx* ]]; then
    # SCALE's -ptx emits LLVM IR for a single AMD arch (compute_NN means sm_NN), so it can't
    # cover several. -fatbin packs one image per arch into an archive cuModuleLoadData
    # accepts. Drop -c, which would stop the driver before it packs them.
    # shellcheck disable=SC2016
    sed -i 's/nvccflags="\$nvccflags -ptx"/nvccflags="$nvccflags -fatbin"; NVCC_C=""/' ffmpeg/configure
    # shellcheck disable=SC2016
    grep -qF 'nvccflags="$nvccflags -fatbin"; NVCC_C=""' ffmpeg/configure
    gencode="$(cuda_sass_gencode_flags)"
else
    # -ptx only allows one arch. PTX for the oldest is JIT-compiled for the rest.
    oldest="$(cuda_oldest_arch)"
    gencode="$(CUDAARCHS="${oldest}" cuda_gencode_flags)"
fi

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
