#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# Runs every NVBench benchmark built by 01-build-cuda.sh, the way
# cccl/docs/cub/benchmarking.rst ("Running all benchmarks") does, saving
# NVBench's JSON and Markdown per benchmark. Compare two runs' JSON with
# cccl/build/benchmark/_deps/nvbench-src/python/scripts/nvbench_compare.py.
#
# Optional environment:
#  - CCCL_BENCH_FILTER: regex selecting benchmarks by name (default: all), e.g.
#    '^cub\.bench\.(reduce|scan)\.'. A full run takes many hours.
#  - CCCL_BENCH_ARGS: extra NVBench arguments, e.g. to restrict axes:
#    "-a Elements{io}[pow2]=28".

RESULTS_DIR="${RESULTS_DIR:-/tmp/ci_benchmarks}"
filter="${CCCL_BENCH_FILTER:-.}"
read -r -a extra_args <<<"${CCCL_BENCH_ARGS:-}"

if [[ -n "${SCALE_ENV:-}" ]]; then
    mode="scale"
else
    mode="nvidia-cuda"
fi
out="${RESULTS_DIR}/cccl.${mode}.${TEST_GPU_ARCH}.$(date '+%Y%m%d-%H%M%S')"
out+=".r${BENCHMARK_REPEAT:-1}"
mkdir -p "$out"

if command -v scaleinfo >/dev/null 2>&1; then
    scaleinfo >"$out/scale_info.txt" || true
elif command -v nvidia-smi >/dev/null 2>&1; then
    nvidia-smi >"$out/gpu_info.txt" || true
fi

mapfile -t benches < <(
    find cccl/build/benchmark/bin -name '*.bench.*' -type f -executable \
        -printf '%f\n' | grep -E "$filter" | sort
)
if [[ "${#benches[@]}" == 0 ]]; then
    log "No benchmarks match '${filter}'."
    exit 1
fi

# benchmark.py restricts the visible devices with -d, so device 0 is the one
# it picked.
failures=()
i=0
for b in "${benches[@]}"; do
    i=$((i + 1))
    log "=== ${b} (${i}/${#benches[@]}) ==="
    if ! "cccl/build/benchmark/bin/${b}" -d 0 \
        --stopping-criterion entropy \
        --json "${out}/${b}.json" \
        --md "${out}/${b}.md" \
        "${extra_args[@]}"; then
        failures+=("$b")
    fi
done

for b in "${failures[@]}"; do
    log "Failed: ${b}"
done
log "${#failures[@]}/${#benches[@]} benchmarks failed. Results in ${out}"

if ! compgen -G "${out}/*.json" >/dev/null; then
    log "No benchmark produced results."
    exit 1
fi
