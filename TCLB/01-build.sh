#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

cd TCLB
./tools/install.sh rdep
make configure
# TCLB takes one compute capability, and builds PTX for it alone (-arch=compute_NN). Give it
# the oldest, then build for every arch.
oldest="$(cuda_oldest_arch)"
gencode="$(cuda_gencode_flags)"
./configure --with-cuda-arch="${oldest}"
sed -i "s|-arch=compute_${oldest}\b|${gencode}|" CLB/config.mk
grep -qF -- "${gencode}" CLB/config.mk
make d2q9 -j"$(nproc)"
