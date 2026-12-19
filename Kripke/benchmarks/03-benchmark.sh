#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# The LLNL benchmark problem (48 groups, 80 directions in 80 sets, GDZ layout) on one GPU, at
# per-GPU zone counts from the low end of its single-node reference range (40x40x40 per rank).
# KRIPKE_BENCH_ZONES overrides the list of sizes. One CSV row per size: the figures of merit and
# Kripke's own per-kernel timers.
read -ra ZONES <<<"${KRIPKE_BENCH_ZONES:-40,40,40 48,48,48}"
OUT="${RESULTS_DIR:-$(realpath .)}/kripke.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}.$(date -u +%Y%m%d%H%M%S).csv"

rm -rf bench
mkdir bench
for z in "${ZONES[@]}"; do
    ./build/kripke.exe --layout GDZ --groups 48 --quad 80 --dset 80 --zones "${z}" \
        >"bench/${z//,/x}.txt"
done

python3 - bench "${ZONES[@]}" >"${OUT}" <<'PY'
import csv, re, sys
out = csv.writer(sys.stdout)
names = None
for z in sys.argv[2:]:
    text = open(f"{sys.argv[1]}/{z.replace(',', 'x')}.txt").read()
    timers = dict(zip(re.search(r"TIMER_NAMES:(.*)", text)[1].split(","),
                      re.search(r"TIMER_DATA:(.*)", text)[1].split(",")))
    if names is None:
        names = sorted(timers)
        out.writerow(["zones", "unknowns", "throughput", "grind_time_s"] + [f"{n}_s" for n in names])
    out.writerow([z.replace(",", "x"), re.search(r"Number of unknowns: (\d+)", text)[1],
                  re.search(r"Throughput:\s*(\S+)", text)[1],
                  re.search(r"Grind time :\s*(\S+)", text)[1]] + [timers[n] for n in names])
PY
cat "${OUT}"
if [[ $(wc -l <"${OUT}") -le 1 ]]; then
    log "No results"
    exit 1
fi
