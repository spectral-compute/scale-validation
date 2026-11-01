"""Times AerSimulator GPU runs of a fixed set of circuits; writes a CSV row per case."""

import argparse
import csv
import sys
import time

import numpy as np
from qiskit import QuantumCircuit, transpile
from qiskit.circuit.library import QFT, quantum_volume
from qiskit.quantum_info import SparsePauliOp
from qiskit_aer import AerSimulator
from qiskit_aer.noise import NoiseModel, depolarizing_error


def noise_model():
    nm = NoiseModel()
    nm.add_all_qubit_quantum_error(depolarizing_error(1e-3, 1), ["u", "sx", "x", "rz"])
    nm.add_all_qubit_quantum_error(depolarizing_error(1e-2, 2), ["cx"])
    return nm


def qv(n, depth=None, measure=True):
    c = quantum_volume(n, depth or n, seed=1234)
    if measure:
        c.measure_all()
    return c


def qft(n):
    c = QuantumCircuit(n)
    c.h(range(n))
    c.compose(QFT(n), inplace=True)
    c.measure_all()
    return c


def expval(n):
    c = qv(n, 10, measure=False)
    rng = np.random.default_rng(1)
    paulis = ["".join(rng.choice(list("IXYZ"), n)) for _ in range(32)]
    c.save_expectation_value(SparsePauliOp(paulis, coeffs=rng.random(32)), range(n))
    return c


def unitary(n):
    c = qv(n, measure=False)
    c.save_unitary()
    return c


# name -> (circuits factory, run options)
CASES = {
    "qv20": (lambda: qv(20), dict(shots=100)),
    "qv24": (lambda: qv(24), dict(shots=100)),
    "qv27": (lambda: qv(27), dict(shots=100)),
    "qv27_single": (lambda: qv(27), dict(shots=100, precision="single")),
    "qft28": (lambda: qft(28), dict(shots=100)),
    "expval24": (lambda: expval(24), dict()),
    "many_qv14": (lambda: [qv(14) for _ in range(64)], dict(shots=100)),
    "noisy_qv16_batched": (
        lambda: qv(16),
        dict(shots=2000, noise_model=noise_model(), batched_shots_gpu=True),
    ),
    "noisy_qv16": (lambda: qv(16), dict(shots=2000, noise_model=noise_model())),
    "dm_noisy_qv12": (
        lambda: qv(12),
        dict(shots=1000, method="density_matrix", noise_model=noise_model()),
    ),
    "unitary11": (lambda: unitary(11), dict(method="unitary")),
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--repeats", type=int, default=3)
    ap.add_argument("--device", default="GPU")
    ap.add_argument("cases", nargs="*", default=list(CASES))
    args = ap.parse_args()

    sim = AerSimulator(device=args.device, seed_simulator=42)
    if args.device not in sim.available_devices():
        sys.exit(f"{args.device} not in {sim.available_devices()}")

    with open(args.out, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["case", "wall_s_min", "wall_s_median", "aer_s_min"])
        for name in args.cases:
            make, opts = CASES[name]
            circs = make()
            circs = transpile(circs, sim, optimization_level=0, seed_transpiler=7)
            walls, aers = [], []
            # The first run is a warm-up.
            for i in range(args.repeats + 1):
                t = time.perf_counter()
                result = sim.run(circs, **opts).result()
                wall = time.perf_counter() - t
                if not result.success:
                    sys.exit(f"{name}: {result.status}")
                if i:
                    walls.append(wall)
                    aers.append(result.time_taken)
            row = [name, min(walls), float(np.median(walls)), min(aers)]
            print(*row, sep=",", flush=True)
            w.writerow(row)


main()
