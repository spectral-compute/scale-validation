#!/usr/bin/env bash
# shellcheck disable=2317,2329
. "$(dirname "$0")"/../util/prelude.sh
source "$SCALE_VALIDATION/util/checks.sh"

# Upstream's 3D dam break, at twice its particle spacing so the CPU reference stays quick, run for
# 0.5 s with several formulations. Each GPU run's fluid energies are checked against the CPU build's.
# GPU and CPU legitimately drift apart for some formulations (NVIDIA and native HIP do too), so
# each variant has its own tolerance on the kinetic energy (J), roughly twice the worst drift seen
# on NVIDIA, HIP and SCALE. The fluid starts with ~123 J of potential energy.
BIN="$(realpath DualSPHysics/bin/linux)"
CASE="$(realpath DualSPHysics/examples/main/01_DamBreak)"
export LD_LIBRARY_PATH="${BIN}:${LD_LIBRARY_PATH:-}"
COMPARE="${SCRIPT_DIR}/compare.py"
OUT=dambreak3d
TMAX=0.5

rm -rf "${OUT}"
"${BIN}/GenCase_linux64" "${CASE}/CaseDambreak_Def" "${OUT}/case/CaseDambreak" -save:all -dp:0.017 \
    >"${OUT}.gencase.log"

run() {
    local mode="$1" dir="$2"
    shift 2
    local bin="${BIN}/DualSPHysics5.4_linux64"
    [ "${mode}" = cpu ] && bin="${BIN}/DualSPHysics5.4CPU_linux64"
    "${bin}" "-${mode}" "${OUT}/case/CaseDambreak" "${dir}" -tmax:"${TMAX}" "$@" >"${dir}.log" &&
        "${BIN}/PartVTK_linux64" -dirdata "${dir}/data" -saveenergy "${dir}/Energy" >/dev/null &&
        "${BIN}/MeasureTool_linux64" -dirdata "${dir}/data" -points "${CASE}/CaseDambreak_PointsVelocity.txt" \
            -onlytype:-all,+fluid -vars:-all,+vel.x -savecsv "${dir}/Vel" >/dev/null
}

variant() {
    local name="$1" tol="$2"
    shift 2
    local dir="${OUT}/${name}"
    mkdir -p "${dir}"
    run cpu "${dir}/cpu" "$@" && run gpu "${dir}/gpu" "$@" &&
        grep -A10 'Simulation finished' "${dir}/gpu/Run.out" | grep 'Steps' &&
        python3 "${COMPARE}" series "${dir}/gpu/Energy.csv" "${dir}/cpu/Energy.csv" 'E. Kinetic [J]' "${tol}" 0.49 &&
        python3 "${COMPARE}" series "${dir}/gpu/Energy.csv" "${dir}/cpu/Energy.csv" 'E. Potential [J]' "${tol}" 0.49
}

# The case's own settings: Verlet, cubic spline, artificial viscosity, DDT 2.
check "default" variant default 0.05
check "default: velocity probe" \
    python3 "${COMPARE}" series "${OUT}/default/gpu/Vel_Vel.x.csv" "${OUT}/default/cpu/Vel_Vel.x.csv" Vel.x_1 0.02 0.49
check "symplectic, Wendland, DDT 3, shifting" variant symplectic 0.5 -symplectic -wendland -ddt:3 -shifting:full
check "laminar+SPS viscosity, DDT 1" variant lamsps 0.5 -viscolamsps:1e-6 -ddt:1
check "advanced shifting" variant fulladv 1.6 -symplectic -shifting:fulladv
check "half cell mode" variant half 0.05 -cellmode:half
check "PIPS" variant pips 0.05 -svpips:1:100

check_exit
