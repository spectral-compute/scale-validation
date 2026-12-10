#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone CUDA_Monte_Carlo_Options_Pricing https://github.com/JesseVos/CUDA_Monte_Carlo_Options_Pricing.git \
    "$(get_version CUDA_Monte_Carlo_Options_Pricing)"
