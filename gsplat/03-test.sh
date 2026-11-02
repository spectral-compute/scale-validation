#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

source .venv/bin/activate

# As upstream's GPU CI: test the installed wheel rather than the source tree (pytest.ini puts the
# source tree on sys.path), with its known-marginal FP comparisons marked xfail.
cd gsplat
rm gsplat/__init__.py

# PyTorch is built without NCCL. The rasterization tests' single-rank process group works with gloo;
# the tests of distributed=True itself insist on NCCL, so fail.
sed -Ee 's|init_process_group\(backend="nccl", |init_process_group(backend="nccl" if torch.distributed.is_nccl_available() else "gloo", |' \
    -i tests/conftest.py
grep -q 'is_nccl_available() else "gloo"' tests/conftest.py
export GSPLAT_DISABLE_JIT=1
export GPU_CI_XFAIL=1
python -c "import gsplat; print('gsplat:', gsplat.__file__)"
python -m pytest -sv
