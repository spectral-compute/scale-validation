#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh
. "${SCALE_VALIDATION}/util/checks.sh"

python3 -m venv venv
venv/bin/pip install -r instant-ngp/requirements.txt

cd instant-ngp
mkdir -p ../out

# run.py never finishes if training stops early (e.g. NeRF training finding no samples): bound each run.
RUN_TIMEOUT=1800

# Trains one of the bundled scenes with scripts/run.py, then checks the final training loss (the
# last tqdm postfix) against an upper bound.
# <name> <max loss> <run.py args...>
train() {
    local name="$1" max_loss="$2"
    shift 2
    timeout "${RUN_TIMEOUT}" ../venv/bin/python scripts/run.py "$@" 2>&1 | tee "../out/${name}.log" || return 1
    local loss
    loss=$(tr '\r' '\n' <"../out/${name}.log" | grep -o 'loss=[0-9.e+-]*' | tail -1 | cut -d= -f2)
    echo "${name}: final loss ${loss} (limit ${max_loss})"
    [[ -n "${loss}" ]] && python3 -c "import sys; sys.exit(not ${loss} <= ${max_loss})"
}

# NeRF on the fox, evaluating PSNR on the training views.
check_nerf_fox() {
    timeout "${RUN_TIMEOUT}" ../venv/bin/python scripts/run.py --scene data/nerf/fox --n_steps 5000 \
        --test_transforms data/nerf/fox/transforms.json 2>&1 | tee ../out/nerf_fox.log || return 1
    local psnr
    psnr=$(grep -o '^PSNR=[0-9.]*' ../out/nerf_fox.log | cut -d= -f2)
    echo "nerf_fox: PSNR ${psnr} dB"
    [[ -n "${psnr}" ]] && python3 -c "import sys; sys.exit(not ${psnr} >= ${NERF_FOX_MIN_PSNR})"
}

NERF_FOX_MIN_PSNR=25
check "NeRF fox (PSNR)" check_nerf_fox
check "SDF armadillo" train sdf_armadillo 0.005 --scene data/sdf/armadillo.obj --n_steps 5000
check "Image albert" train image_albert 5e-5 --scene data/image/albert.exr --n_steps 5000
check_exit
