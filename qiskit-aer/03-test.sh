#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

source venv/bin/activate
cd qiskit-aer

# Like upstream's CI: drop the source package, so the tests import the installed one.
rm -rf qiskit_aer

# The tests are parametrised over AerSimulator().available_devices(): make sure the GPU is one.
python -c '
from qiskit_aer import AerSimulator
devices = AerSimulator().available_devices()
print("Available devices:", devices)
assert "GPU" in devices
'

# stestr runs a worker per core by default, each with its own GPU context: too many on big hosts.
CONCURRENCY="${QISKIT_AER_TEST_CONCURRENCY:-$(($(nproc) < 8 ? $(nproc) : 8))}"
stestr run --slowest --concurrency "${CONCURRENCY}"
