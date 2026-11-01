#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# Upstream's 3D dam break at full resolution (171k particles) for 0.2 s of simulated time, with
# DualSPHysics's own per-phase GPU timers.
BIN="$(realpath DualSPHysics/bin/linux)"
export LD_LIBRARY_PATH="${BIN}:${LD_LIBRARY_PATH:-}"
OUT=benchmark3d
RESULTS="${RESULTS_DIR:-.}/dualsphysics.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}.$(date +%Y%m%d%H%M%S).csv"

[ -e "${OUT}/case/CaseDambreak.xml" ] ||
    "${BIN}/GenCase_linux64" DualSPHysics/examples/main/01_DamBreak/CaseDambreak_Def \
        "${OUT}/case/CaseDambreak" -save:all >"${OUT}.gencase.log"

rm -rf "${OUT}/run"
"${BIN}/DualSPHysics5.4_linux64" -gpu "${OUT}/case/CaseDambreak" "${OUT}/run" -tmax:0.2 -svtimers:1 -sv:none \
    >"${OUT}.log"

# "Name....: value sec." lines, from the simulation summary and the [GPU Timers] section.
sed -n '/Simulation finished/,/\[Output files\]/p' "${OUT}/run/Run.out" |
    sed -En 's/^([A-Za-z][A-Za-z -]*[A-Za-z])\.+: ([0-9.,]+).*/\1;\2/p' | sed 's/,//g; s/;/,/' |
    tee "${RESULTS}"
grep -q '^Simulation Runtime' "${RESULTS}"
