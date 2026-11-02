#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")"/../../util/prelude.sh

# Training throughput (steps/s, excluding the first WARMUP steps: JIT compilation, occupancy grid
# set-up) and rendering time for the bundled scenes, through instant-ngp's Python bindings.
STEPS="${INGP_BENCHMARK_STEPS:-5000}"
WARMUP=200
OUT="${RESULTS_DIR:-$(realpath .)}/instant-ngp.${BENCHMARK_COMPILER:-unknown}.${TEST_GPU_ARCH}.$(date -u +%Y%m%d%H%M%S).csv"

if [[ ! -d venv ]]; then
    python3 -m venv venv
    venv/bin/pip install -r instant-ngp/requirements.txt
fi

cd instant-ngp
echo "scene,steps,steps_per_s,render_ms" >"${OUT}"
for scene in data/nerf/fox data/sdf/armadillo.obj data/image/albert.exr; do
    ../venv/bin/python - "${scene}" "${STEPS}" "${WARMUP}" "${OUT}" <<'PY'
import os, sys, time
sys.path.insert(0, "scripts")
from common import *  # Finds pyngp in build/.
import pyngp as ngp

scene, steps, warmup, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
testbed = ngp.Testbed()
testbed.root_dir = os.getcwd()
testbed.load_training_data(scene)
testbed.shall_train = True

while testbed.training_step < warmup:
    testbed.frame()
start = time.perf_counter()
first = testbed.training_step
while testbed.training_step < steps:
    testbed.frame()
elapsed = time.perf_counter() - start
rate = (testbed.training_step - first) / elapsed

testbed.shall_train = False
testbed.render(1920, 1080, 1, True)
start = time.perf_counter()
for _ in range(5):
    testbed.render(1920, 1080, 4, True)
render_ms = (time.perf_counter() - start) / 5 * 1000

name = os.path.basename(scene).split(".")[0]
print(f"{name}: {rate:.1f} steps/s, {render_ms:.1f} ms per 1920x1080 4 spp render, loss {testbed.loss:.3g}")
with open(out, "a") as f:
    f.write(f"{name},{steps},{rate:.2f},{render_ms:.2f}\n")
PY
done
cat "${OUT}"
