#!/usr/bin/env bash
# shellcheck disable=2329
. "$(dirname "$0")"/../util/prelude.sh

source "$SCALE_VALIDATION/util/checks.sh"

# The benchmark's verification rule: every iteration's particle count and change must match a CPU
# run with the same inputs. Kripke has kernels for each of the six data layouts; each is run on a
# small problem split into several group, direction and zone sets, on the GPU and sequentially.
# shellcheck disable=SC2054 # Kripke's own comma-separated values.
ARGS=(--groups 16 --quad 32 --gset 2 --dset 8 --zones 12,14,10 --zset 2,2,1 --legendre 2 --niter 4)

mkdir -p out

check_layout() {
    local layout="$1" arch
    for arch in CUDA Sequential; do
        ./build/kripke.exe --arch "${arch}" --layout "${layout}" "${ARGS[@]}" >"out/${layout}-${arch}.txt" ||
            return 1
    done
    grep "iter " "out/${layout}-CUDA.txt" >"out/${layout}-CUDA.iters" &&
        grep "iter " "out/${layout}-Sequential.txt" >"out/${layout}-Sequential.iters" &&
        [[ $(wc -l <"out/${layout}-CUDA.iters") -eq 4 ]] &&
        diff "out/${layout}-Sequential.iters" "out/${layout}-CUDA.iters"
}

for layout in DGZ DZG GDZ GZD ZDG ZGD; do
    check "${layout} layout matches the CPU" check_layout "${layout}"
done
check_exit
