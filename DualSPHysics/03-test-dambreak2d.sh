#!/usr/bin/env bash
# shellcheck disable=2317,2329
. "$(dirname "$0")"/../util/prelude.sh
source "$SCALE_VALIDATION/util/checks.sh"

# Upstream's 2D dam-break validation case: the Swl_z003 gauge measures the dam tip's position, which
# upstream compares with Koshizuka & Oka's experiment. Check the GPU run against the experiment and
# against the CPU build. Both run to 0.8 s, past the experiment's last point.
BIN="$(realpath DualSPHysics/bin/linux)"
CASE="$(realpath DualSPHysics/examples/main/01_DamBreak)"
export LD_LIBRARY_PATH="${BIN}:${LD_LIBRARY_PATH:-}"
COMPARE="${SCRIPT_DIR}/compare.py"
OUT=dambreak2d
TMAX=0.8
TIP=GaugesSWL_Swl_z003.csv

rm -rf "${OUT}"
"${BIN}/GenCase_linux64" "${CASE}/CaseDambreakVal2D_Def" "${OUT}/case/CaseDambreakVal2D" -save:all >"${OUT}.gencase.log"

run() {
    local mode="$1"
    shift
    "$@" "-${mode}" "${OUT}/case/CaseDambreakVal2D" "${OUT}/${mode}" -tmax:"${TMAX}" >"${OUT}.${mode}.log" &&
        grep -A3 'Simulation finished' "${OUT}/${mode}/Run.out"
}

check "CPU run" run cpu "${BIN}/DualSPHysics5.4CPU_linux64"
check "GPU run" run gpu "${BIN}/DualSPHysics5.4_linux64"

# The CPU build itself is up to 0.34 m from the experiment.
check "GPU dam tip vs experiment" \
    python3 "${COMPARE}" experiment "${OUT}/gpu/${TIP}" 'swlx [m]' \
    "${CASE}/EXP_X-DamTipPosition_Koshizula&Oka1996.txt" 0.4

check "GPU dam tip vs CPU" \
    python3 "${COMPARE}" series "${OUT}/gpu/${TIP}" "${OUT}/cpu/${TIP}" 'swlx [m]' 0.05

check_exit
