#!/usr/bin/env python3
# Flattens the <kernel>_factor_<n>-kernel-run-data.csv files of a run_tier_*.sh output directory
# into one CSV on stdout: one row per kernel, variant, tuning and problem size.
import csv
import glob
import os
import re
import sys

out = csv.writer(sys.stdout)
out.writerow(["kernel", "variant", "tuning", "factor", "problem_size", "checksum", "seconds_per_rep",
              "gib_per_s", "gflop_per_s"])
rows = []
for path in glob.glob(os.path.join(sys.argv[1], "*_factor_*-kernel-run-data.csv")):
    factor = int(re.search(r"_factor_(\d+)-kernel-run-data\.csv$", path).group(1))
    with open(path) as f:
        lines = [l for l in f if "," in l]
    header = [h.strip() for h in lines[0].split(",")]
    for line in lines[1:]:
        r = dict(zip(header, (v.strip() for v in line.split(","))))
        rows.append([r["Kernel"], r["Variant"], r["Tuning"], factor, int(r["Problem size"]), r["Checksum"],
                     r["Mean time per rep (sec.)"], r["Mean Bandwidth (GiB per sec.)"],
                     r["Mean flops (gigaFLOP per sec.)"]])
rows.sort(key=lambda r: (r[0], r[1], r[2], r[3]))
out.writerows(rows)
