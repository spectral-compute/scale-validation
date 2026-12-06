#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Performance of three of the Max Planck Institute benchmark systems, in ns/day.
#
# Every task GROMACS can offload runs on the GPU (update and constraints do where the system
# allows), and PME tuning is off so that every toolchain runs the same kernels on the same grid.
#
# GROMACS's default is a thread per hardware thread (256 on our test machines), which is slower
# and much noisier than a pinned 32.
NTOMP=$(($(nproc) < 32 ? $(nproc) : 32))
BENCH_DIR="data/MaxPlanckInstituteGromacsBenchmarks"
mkdir -p "$BENCH_DIR"

declare -A NSTEPS=(
    [benchMEM]=20000
    [benchRIB]=2000
    [benchPEP]=400
)

RESULTS="${RESULTS_DIR:-$(realpath .)/benchmarks}"
mkdir -p "$RESULTS"
CSV="${RESULTS}/gromacs.${BENCHMARK_COMPILER:-scale}.${TEST_GPU_ARCH}.$(date -u +%Y%m%dT%H%M%SZ).csv"
echo "benchmark,ns_per_day" >"$CSV"

# GMXRC doesn't like the strict error flags we use in our scripts
set +ETeuo pipefail
source "install/bin/GMXRC"
set -ETeuo pipefail

# On gfx90a, SCALE's defaults are slow for GROMACS (benchMEM 170 ns/day instead of 201). GROMACS's
# CUDA backend picks analytical Ewald for compute capability 8.9, where its HIP backend picks the
# faster tabulated kernel on this GPU. SCALE gives gfx9 one compute queue, which serialises the PME
# and nonbonded streams, and copies device-to-host with kernels rather than SDMA.
if [ "${BENCHMARK_COMPILER:-scale}" == "scale" ] && [ "$TEST_GPU_ARCH" == "gfx90a" ]; then
    export GMX_GPU_NB_TAB_EWALD=1 SCALE_AMD_COMPUTE_QUEUE_COUNT=3 SCALE_AMD_SDMA_QUEUE_COUNT=1
fi

for NAME in benchMEM benchRIB benchPEP; do
    if [ ! -e "$BENCH_DIR/$NAME.tpr" ]; then
        wget -nv "https://data.spectralcompute.co.uk/gromacs/$NAME.zip" -O "$BENCH_DIR/$NAME.zip"
        unzip -o "$BENCH_DIR/$NAME.zip" -d "$BENCH_DIR"
    fi

    RUN_DIR="$(realpath .)/bench-run/$NAME"
    rm -rf "$RUN_DIR"
    mkdir -p "$RUN_DIR"

    # GROMACS's HIP backend faults (hipErrorIllegalAddress) when benchPEP updates on the GPU, which
    # "auto" picks for it. The other systems pick CPU update anyway.
    UPDATE=auto
    if [ "${BENCHMARK_COMPILER:-}" == "hip" ] && [ "$NAME" == "benchPEP" ]; then
        UPDATE=cpu
    fi

    log "Running $NAME"
    (
        cd "$RUN_DIR"
        gmx mdrun -s "../../$BENCH_DIR/$NAME.tpr" -ntmpi 1 -ntomp "$NTOMP" -pin on \
            -nb gpu -pme gpu -bonded gpu -update "$UPDATE" \
            -notunepme -nsteps "${NSTEPS[$NAME]}" -resethway -noconfout
    )
    echo "$NAME,$(grep 'Performance:' "$RUN_DIR/md.log" | awk '{print $2}')" >>"$CSV"
done

column -s, -t "$CSV"
