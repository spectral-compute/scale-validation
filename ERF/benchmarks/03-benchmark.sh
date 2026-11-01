#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# Runs each problem for a fixed number of steps on one rank, without plot or checkpoint files, and
# records the median of ERF's own per-step wall time (milliseconds, lower is better), skipping the
# first few steps as warm-up.
WARMUP=3
OUT="${RESULTS_DIR:-$(realpath .)}/erf.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}.$(date -u +%Y%m%d%H%M%S).csv"
EXE="$(realpath build/Exec/erf_exec)"
EXEC_DIR="$(realpath ERF/Exec)"

echo "problem,median_step_ms,total_s" >"${OUT}"
# problems.txt lines are "<name> <inputs file, relative to ERF/Exec> <steps> [<overrides>...]".
while read -r name inputs steps overrides <&3; do
    # Inputs refer to files beside them (soundings and the like).
    rm -rf "bench-${name}"
    cp -r "${EXEC_DIR}/$(dirname "${inputs}")" "bench-${name}"
    pushd "bench-${name}" >/dev/null
    # shellcheck disable=SC2086 # The overrides are separate words.
    "${EXE}" "$(basename "${inputs}")" max_step="${steps}" erf.plot_int_1=-1 erf.plot_int_2=-1 erf.check_int=-1 \
        ${overrides} | tee bench.log
    popd >/dev/null

    median=$(sed -nE 's/^Timestep time = ([0-9.e+-]+) seconds\./\1/p' "bench-${name}/bench.log" |
        tail -n +$((WARMUP + 1)) | sort -g | awk '{ v[NR] = $1 } END { if (NR) printf "%.3f", 1000 * v[int((NR + 1) / 2)] }')
    total=$(sed -nE 's/^Total Time: ([0-9.e+-]+)/\1/p' "bench-${name}/bench.log")
    if [[ -z "${median}" || -z "${total}" ]]; then
        echo "No timings from ${name}" >&2
        exit 1
    fi
    echo "${name},${median},${total}" >>"${OUT}"
done 3<"$(dirname "$0")"/problems.txt
cat "${OUT}"
