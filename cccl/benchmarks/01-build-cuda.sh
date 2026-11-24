#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh
# shellcheck source=../common.bash
. "${SCRIPT_DIR}/../common.bash"

# Overrides ../01-build.sh for benchmark.py: build just the NVBench benchmarks
# (CUB, Thrust and libcudacxx) with upstream's `benchmark` preset, as described
# in cccl/docs/cub/benchmarking.rst. The preset has no binaryDir, so
# configure_preset's -B is what places it.
configure_preset benchmark

# Build what builds: comparing toolchains is still useful over the benchmarks
# that do, so only fail if none did. test.sh's 01-build.sh is the place that
# reports build failures.
if ! build_preset benchmark; then
    log "Some benchmarks failed to build; see above."
fi

if ! compgen -G "cccl/build/benchmark/bin/*.bench.*" >/dev/null; then
    log "No benchmarks were built."
    exit 1
fi
