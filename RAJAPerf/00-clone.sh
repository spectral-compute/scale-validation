#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# The LLNL benchmark release (run scripts, reference data) and, as its submodule, the RAJA
# Performance Suite release it was made with.
do_clone RAJAPerf-Benchmark https://github.com/llnl/RAJAPerf-Benchmark.git "$(get_version RAJAPerf)"
