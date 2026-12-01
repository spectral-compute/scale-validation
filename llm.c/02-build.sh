#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Disable nccl. The makefile uses dpkg and grep to see if it's installed, which makes
# it false-positive on any package with the substring "nccl" in its name (such as
# `libvncclient1`. Lulz.
export NO_MULTI_GPU=1

# The files dev/download_starter_pack.sh fetches from Hugging Face, from our
# copy instead, in the same places.
url=https://data.spectralcompute.co.uk/llm.c
mkdir -p llm.c/dev/data/tinyshakespeare llm.c/dev/data/hellaswag
for f in gpt2_124M.bin gpt2_124M_bf16.bin gpt2_124M_debug_state.bin \
    gpt2_tokenizer.bin; do
    wget -nv -O "llm.c/$f" "$url/$f"
done
for f in tiny_shakespeare_train.bin tiny_shakespeare_val.bin; do
    wget -nv -O "llm.c/dev/data/tinyshakespeare/$f" "$url/$f"
done
wget -nv -O llm.c/dev/data/hellaswag/hellaswag_val.bin \
    "$url/hellaswag_val.bin"

# TODO: Needs several things, this may not be an exhaustive list:
# - https://gitlab.com/spectral-ai/engineering/cuda/platform/redscale/-/issues/121
# - https://gitlab.com/spectral-ai/engineering/cuda/platform/redscale/-/issues/329
#make train_gpt2cu

# Build the old version, at least!
make -O -C llm.c train_gpt2fp32cu test_gpt2fp32cu
