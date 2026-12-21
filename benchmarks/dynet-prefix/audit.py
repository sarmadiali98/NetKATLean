"""Audit the saved DyNetKAT prefix comparison without external tools."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import statistics

from run import inputs

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent


def audit(directory: Path, check_sources: bool = False) -> int:
    manifest = json.loads((directory / "manifest.json").read_text())
    data, expected = inputs()
    if (directory / "inputs.tsv").read_text() != data:
        raise ValueError("Input mismatch")
    if hashlib.sha256(data.encode()).hexdigest() != manifest["inputs_sha256"]:
        raise ValueError("Input hash mismatch")
    if check_sources:
        for name, digest in manifest["sources_sha256"].items():
            if hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != digest:
                raise ValueError(f"Source hash mismatch: {name}")
    with (directory / "observations.csv").open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    indexed = {}
    for row in rows:
        key = row["case"], int(row["sample"])
        if key in indexed or row["verdict"] != str(expected[key[0]]).lower():
            raise ValueError(f"Duplicate or incorrect observation: {key}")
        if any(int(row[field]) < 0 for field in ("lean_ns", "katch_ns", "katch_parse_ns")):
            raise ValueError(f"Negative timing: {key}")
        indexed[key] = row
    count = manifest["samples"]
    if count < 1 or set(indexed) != {(name, i) for name in expected for i in range(count)}:
        raise ValueError("Observation keys mismatch")
    with (directory / "summary.csv").open(newline="") as stream:
        summary = list(csv.DictReader(stream))
    if [r["case"] for r in summary] != list(expected):
        raise ValueError("Summary cases mismatch")
    for row in summary:
        name = row["case"]
        if row["verdict"] != str(expected[name]).lower() or int(row["samples"]) != count:
            raise ValueError(f"Summary verdict or count mismatch: {name}")
        for engine in ("lean", "katch"):
            median = statistics.median(int(indexed[name, i][engine + "_ns"]) for i in range(count))
            if float(row[engine + "_median_ns"]) != median:
                raise ValueError(f"Summary median mismatch: {name}, {engine}")
    return len(rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", nargs="?", type=Path, default=HERE / "results-cpu4")
    parser.add_argument("--check-sources", action="store_true")
    args = parser.parse_args()
    print(f"{audit(args.directory, args.check_sources)} observations verified")
