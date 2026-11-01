#!/usr/bin/env python3
"""Compare DualSPHysics time series (semicolon-separated CSVs with a header row naming the time).

  compare.py series <actual.csv> <expected.csv> <column> <abs_tol> [<tmax>]
      Interpolate both files' <column> over time and check that they differ
      by at most abs_tol at each of the expected file's times up to tmax.

  compare.py experiment <actual.csv> <column> <experiment.txt> <abs_tol>
      Same, against a whitespace-separated "time value" file with two header lines.
"""

import sys


def load_csv(path, column):
    with open(path) as f:
        rows = [line.strip().split(";") for line in f if line.strip()]
    # MeasureTool CSVs start with rows of point coordinates; the header is the row naming the time.
    start = next(i for i, r in enumerate(rows) if any(h.lower().startswith("time") for h in r))
    header = [h.strip() for h in rows[start]]
    t = next(i for i, h in enumerate(header) if h.lower().startswith("time"))
    col = header.index(column)
    return [(float(r[t]), float(r[col])) for r in rows[start + 1:]]


def load_experiment(path):
    with open(path, encoding="latin-1") as f:
        lines = f.read().splitlines()[2:]
    return [tuple(map(float, line.split())) for line in lines if line.strip()]


def interp(series, t):
    # Tolerate the last output time being rounded differently.
    if t > series[-1][0] and t - series[-1][0] < 1e-4:
        return series[-1][1]
    for (t0, v0), (t1, v1) in zip(series, series[1:]):
        if t0 <= t <= t1:
            return v0 if t1 == t0 else v0 + (v1 - v0) * (t - t0) / (t1 - t0)
    return None


def compare(actual, expected, tol, tmax=float("inf")):
    worst = (0.0, None)
    compared = 0
    for t, want in expected:
        if t > tmax:
            break
        got = interp(actual, t)
        if got is None:
            print(f"t={t:g}: no data (actual covers {actual[0][0]:g}..{actual[-1][0]:g})")
            return False
        compared += 1
        err = abs(got - want)
        if err > worst[0]:
            worst = (err, t)
        if err > tol:
            print(f"t={t:g}: got {got:g}, expected {want:g} (error {err:g} > {tol:g})")
    print(f"{compared} points compared, max error {worst[0]:g} at t={worst[1]}")
    return compared > 0 and worst[0] <= tol


def main(argv):
    if argv[1] == "series":
        actual, expected, column, tol = argv[2], argv[3], argv[4], float(argv[5])
        tmax = float(argv[6]) if len(argv) > 6 else float("inf")
        ok = compare(load_csv(actual, column), load_csv(expected, column), tol, tmax)
    elif argv[1] == "experiment":
        actual, column, experiment, tol = argv[2], argv[3], argv[4], float(argv[5])
        ok = compare(load_csv(actual, column), load_experiment(experiment), tol)
    else:
        sys.exit(__doc__)
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main(sys.argv)
