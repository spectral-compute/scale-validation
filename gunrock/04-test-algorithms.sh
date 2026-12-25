#!/usr/bin/env bash
# shellcheck disable=2329
. "$(dirname "$0")"/../util/prelude.sh

source "$SCALE_VALIDATION/util/checks.sh"

# Runs the example programs that check their result against a CPU implementation. They exit with 0
# even if the results differ, so look at what they print.
#
# Two more examples compare with the CPU, but aren't run: Gunrock's CUDA backend always throws an
# exception for spmv, and the experimental async_bfs hangs with SCALE on AMD (cause unknown).
mkdir -p graphs out
cp gunrock/datasets/chesapeake/chesapeake.mtx graphs/

# A grid (many small steps) and a power-law graph (few large steps with uneven work), both undirected.
# Small integer weights keep the sums exact, so the results don't depend on the order of additions.
python3 - <<'PY'
import random

rng = random.Random(1)


def write(name, n, edges):
    # Connect the graph, since Gunrock's minimum spanning tree needs that.
    seen = [False] * n
    adjacent = [[] for _ in range(n)]
    for a, b in edges:
        adjacent[a].append(b)
        adjacent[b].append(a)
    for v in range(n):
        if seen[v]:
            continue
        if v:
            edges.add((v - 1, v))
        seen[v] = True
        stack = [v]
        while stack:
            for u in adjacent[stack.pop()]:
                if not seen[u]:
                    seen[u] = True
                    stack.append(u)

    with open(f"graphs/{name}.mtx", "w") as f:
        f.write("%%MatrixMarket matrix coordinate real symmetric\n")
        f.write(f"{n} {n} {len(edges)}\n")
        for a, b in sorted(edges):
            f.write(f"{b + 1} {a + 1} {rng.randint(1, 63)}\n")


side = 128
grid = set()
for y in range(side):
    for x in range(side):
        v = y * side + x
        if x + 1 < side and rng.random() < 0.9:
            grid.add((v, v + 1))
        if y + 1 < side and rng.random() < 0.9:
            grid.add((v, v + side))
write("grid", side * side, grid)

scale = 12
rmat = set()
for _ in range(16 << scale):
    a = b = 0
    for _ in range(scale):
        r = rng.random()
        a = a * 2 + (r >= 0.76)
        b = b * 2 + (0.57 <= r < 0.76 or r >= 0.95)
    if a != b:
        rmat.add((min(a, b), max(a, b)))
write("rmat", 1 << scale, rmat)
PY

function no_errors() {
    local name="$1" exe="$2"
    shift 2
    timeout 300 "build/bin/${exe}" "$@" >"out/${name}.txt" || return 1
    grep "Number of errors" "out/${name}.txt" &&
        grep -qx "Number of errors : 0" "out/${name}.txt"
}

function same_mst_weight() {
    local out="out/mst-$1.txt" gpu cpu
    timeout 300 build/bin/mst --validate -m "graphs/$1.mtx" >"${out}" || return 1
    grep "MST Weight" "${out}"
    gpu="$(sed -n 's/^GPU MST Weight: //p' "${out}")"
    cpu="$(sed -n 's/^CPU MST Weight: //p' "${out}")"
    [[ -n "${gpu}" && "${gpu}" == "${cpu}" ]]
}

for g in chesapeake grid rmat; do
    check "bfs ${g}" no_errors "bfs-${g}" bfs --validate -s 0 -m "graphs/${g}.mtx"
    check "sssp ${g}" no_errors "sssp-${g}" sssp --validate -s 0 -m "graphs/${g}.mtx"
    check "tc ${g}" no_errors "tc-${g}" tc --validate --reduce -m "graphs/${g}.mtx"
    check "color ${g}" no_errors "color-${g}" color "graphs/${g}.mtx"
    check "kcore ${g}" no_errors "kcore-${g}" kcore "graphs/${g}.mtx"
    check "ppr ${g}" no_errors "ppr-${g}" ppr "graphs/${g}.mtx"
    check "mst ${g}" same_mst_weight "${g}"
done

check_exit
