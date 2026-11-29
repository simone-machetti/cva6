#!/usr/bin/env python3
# -----------------------------------------------------------------------------
# Author: Simone Machetti
# SPDX-License-Identifier: Apache-2.0
# -----------------------------------------------------------------------------
"""Lint top_cva6 with Verilator for every combination of the knobs.

The knobs of rtl/top_cva6_pkg.sv are XLEN, DUAL_ISSUE, CACHE, FPU and CVXIF:
32 combinations. Each one is linted with the lint options of the CVA6
repository, and the script fails if any of them reports an error.

    python3 flatten/lint_knobs.py                 # all 32, from the branch root
    python3 flatten/lint_knobs.py XLEN=64 FPU=1   # only the combinations that match
"""

import argparse
import itertools
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

KNOBS = {"XLEN": [32, 64], "DUAL_ISSUE": [0, 1], "CACHE": [0, 1], "FPU": [0, 1], "CVXIF": [0, 1]}

# flows/recipes/rtl_lint.py of the CVA6 repository, VERILATOR_OPTIONS
OPTIONS = ["--lint-only", "--no-timing", "-DPRELOAD=1", "--unroll-count", "256",
           "-Wall", "-Werror-PINMISSING", "-Werror-IMPLICIT", "-Wno-fatal",
           "-Wno-PINCONNECTEMPTY", "-Wno-ASSIGNDLY", "-Wno-DECLFILENAME",
           "-Wno-UNUSED", "-Wno-UNOPTFLAT", "-Wno-BLKANDNBLK", "-Wno-style"]


def lint(root, combo, logs):
    name = "_".join(f"{k.lower()}{v}" for k, v in combo.items())
    cmd = (["verilator"] + OPTIONS + [f"-D{k}={v}" for k, v in combo.items()]
           + ["-f", str(root / "flatten/Flist.flat"), "--top-module", "top_cva6"])
    res = subprocess.run(cmd, env={**os.environ, "CVA6_FLAT_DIR": str(root)},
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    (logs / f"{name}.log").write_text(res.stdout)
    errors = len(re.findall(r"^%Error(?!: Exiting)", res.stdout, re.M))
    warnings = len(re.findall(r"^%Warning", res.stdout, re.M))
    return combo, res.returncode, errors, warnings


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--root", default=".", help="root of the branch (default: .)")
    ap.add_argument("--logs", default="lint_logs", help="folder for the Verilator logs")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("only", nargs="*", metavar="KNOB=VALUE", help="restrict the combinations")
    args = ap.parse_args()

    only = dict(item.split("=") for item in args.only)
    if set(only) - set(KNOBS):
        sys.exit(f"unknown knob: {sorted(set(only) - set(KNOBS))}")
    combos = [dict(zip(KNOBS, values)) for values in itertools.product(*KNOBS.values())]
    combos = [c for c in combos if all(str(c[k]) == v for k, v in only.items())]
    root, logs = Path(args.root).resolve(), Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)

    bad = 0
    with ThreadPoolExecutor(args.jobs) as pool:
        for combo, code, errors, warnings in pool.map(lambda c: lint(root, c, logs), combos):
            bad += code != 0
            print(f"{'ok  ' if code == 0 else 'FAIL'} "
                  + " ".join(f"{k}={v}" for k, v in combo.items())
                  + f"   {errors} errors, {warnings} warnings", flush=True)
    print(f"{len(combos) - bad} of {len(combos)} combinations lint without errors")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
