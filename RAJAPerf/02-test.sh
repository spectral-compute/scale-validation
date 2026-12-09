#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# RAJAPerf's own test (test/test-raja-perf-suite.cpp, which is all ctest runs): a check-run of every
# kernel, variant and tuning on small problems, each checksum compared with the sequential
# variant's. It's run here directly, as that test does, so that kernels can be excluded.
args=(--checkrun 3 --show-progress --warmup-disable --outdir checkrun)

# The CUDA variants reduce into managed memory with device-preferred, host-accessed advice. SCALE's
# managed memory is host memory, so PI_ATOMIC's million contended double atomicAdds are PCIe CAS
# loops and take hours.
if [[ -n "${SCALE_ENV:-}" ]]; then
    args+=(--exclude-kernels PI_ATOMIC)
fi

rm -rf build/checkrun
(cd build && ./bin/raja-perf.exe "${args[@]}")

if ! grep -q PASSED build/checkrun/RAJAPerf-checksum.txt; then
    log "No checksums"
    exit 1
fi
# Print "<kernel> <variant-tuning> FAILED ..." for each failure.
if awk 'NF == 1 && /_/ { k = $1 } / FAILED / { print k, $0; bad = 1 } END { exit !bad }' \
    build/checkrun/RAJAPerf-checksum.txt; then
    exit 1
fi
