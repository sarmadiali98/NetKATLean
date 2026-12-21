"""Audit scoped StacKAT comparison evidence offline."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import statistics

from cases import cases, expected
from run import ROOT, inputs

HERE = Path(__file__).resolve().parent


def audit(directory: Path, check_sources: bool = False) -> int:
    manifest = json.loads((directory / "manifest.json").read_text())
    request = json.loads((directory / "inputs.json").read_text())
    if request["cases"] != [list(row) for row in inputs()]:
        raise ValueError("Input corpus differs")
    if request["warmup"] != manifest["warmup"] or request["samples"] != manifest["samples"]:
        raise ValueError("Protocol differs")
    if check_sources:
        for name, digest in manifest["sources_sha256"].items():
            if hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != digest:
                raise ValueError(f"Source hash mismatch: {name}")
    with (directory / "observations.csv").open(newline="") as stream:
        observations = list(csv.DictReader(stream))
    verdicts = expected()
    rows = {}
    for row in observations:
        key = row["case"], int(row["sample"])
        if key in rows or row["verdict"] != str(verdicts[key[0]]).lower():
            raise ValueError(f"Duplicate or incorrect observation: {key}")
        if any(int(row[c]) < 0 for c in ("lean_ns", "native_ns", "native_parse_ns")):
            raise ValueError(f"Negative time: {key}")
        rows[key] = row
    n = manifest["samples"]
    if n < 1 or set(rows) != {(name, i) for name in verdicts for i in range(n)}:
        raise ValueError("Observation keys differ")
    with (directory / "summary.csv").open(newline="") as stream:
        summary = list(csv.DictReader(stream))
    if [row["case"] for row in summary] != [name for name, _, _ in cases()]:
        raise ValueError("Summary cases differ")
    for row in summary:
        name = row["case"]
        if row["verdict"] != str(verdicts[name]).lower() or int(row["samples"]) != n:
            raise ValueError(f"Summary verdict or count differs: {name}")
        for engine in ("lean", "native"):
            median = statistics.median(int(rows[name, i][engine + "_ns"]) for i in range(n))
            if float(row[engine + "_median_ns"]) != median:
                raise ValueError(f"Summary median differs: {name}, {engine}")
    return len(rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check-sources", action="store_true")
    parser.add_argument("directories", nargs="*", type=Path)
    args = parser.parse_args()
    for directory in args.directories or sorted(HERE.glob("results-*")):
        print(f"{directory}: {audit(directory, args.check_sources)} observations verified")
