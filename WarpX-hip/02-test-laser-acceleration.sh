#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Smoke test: WarpX's 3D laser-wakefield example for 20 steps (plotfile output; this build has no openPMD). Passes if
# the run completes and reports its last step; it doesn't check the fields against a reference.
rm -rf run-laser
mkdir run-laser
cd run-laser
../build/bin/warpx.3d ../warpx/Examples/Physics_applications/laser_acceleration/inputs_base_3d \
    max_step=20 diag1.format=plotfile diag1.intervals=1000 | tee warpx.log
grep -qE '^STEP 20 ends' warpx.log
