#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# Upstream's benchmark_all_options: GBM and Heston models, European/Asian/Barrier payoffs, at 10K to
# 10M paths. It times each case 5 times after a warm-up and reports the median, plus the price, which
# should not change between toolchains. The timed region includes the engine's device allocations.
OUT="${RESULTS_DIR:-$(realpath .)}/CUDA_Monte_Carlo_Options_Pricing.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}.$(date -u +%Y%m%d%H%M%S).csv"

build/benchmark_all_options --gpu-only | tee "${OUT}"

# 2 models x 3 payoffs x 4 path counts, plus the header.
[ "$(grep -c ',GPU,' "${OUT}")" -eq 24 ]
