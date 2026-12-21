"""Audit saved three-way observations without downloading or running tools."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import statistics

from heldout_cases import HELDOUT, HELDOUT_EXPECTED, relation
from run_katch import guarded
from timing_cases import EXPECTED, TIMING_CASES

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def audit(directory: Path, check_sources: bool = False) -> int:
    manifest = json.loads((directory / "manifest.json").read_text())
    held_out = manifest["suite"] == "held-out"
    if manifest["suite"] not in ("initial", "held-out"):
        raise ValueError("Unknown suite")
    cases = HELDOUT if held_out else TIMING_CASES
    expected = HELDOUT_EXPECTED if held_out else EXPECTED
    for name, a, b in cases:
        if expected[name] != (relation(a) == relation(b)):
            raise ValueError(f"Independent oracle mismatch: {name}")
    inputs = "".join(f"{name}\t{guarded(a)}\t{guarded(b)}\n" for name, a, b in cases)
    if (directory / "inputs.tsv").read_text() != inputs:
        raise ValueError("Input corpus mismatch")
    if hashlib.sha256(inputs.encode()).hexdigest() != manifest["inputs_sha256"]:
        raise ValueError("Input hash mismatch")
    if check_sources:
        for path, digest in manifest["sources_sha256"].items():
            if sha256(ROOT / path) != digest:
                raise ValueError(f"Source hash mismatch: {path}")
    with (directory / "observations.csv").open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    indexed = {}
    for row in rows:
        key = row["case"], int(row["sample"])
        if key in indexed:
            raise ValueError(f"Duplicate observation: {key}")
        indexed[key] = row
        if row["verdict"] != str(expected[key[0]]).lower():
            raise ValueError(f"Verdict mismatch: {key}")
        for field in ("lean_ns", "native_ns", "katch_ns", "native_parse_ns", "katch_parse_ns"):
            if int(row[field]) < 0:
                raise ValueError(f"Negative time: {key}")
    samples = manifest["samples"]
    if samples < 1 or set(indexed) != {(name, i) for name, _, _ in cases for i in range(samples)}:
        raise ValueError("Observation keys mismatch")
    with (directory / "summary.csv").open(newline="") as stream:
        summary = list(csv.DictReader(stream))
    if [r["case"] for r in summary] != [name for name, _, _ in cases]:
        raise ValueError("Summary cases mismatch")
    for row in summary:
        name = row["case"]
        if row["verdict"] != str(expected[name]).lower() or int(row["samples"]) != samples:
            raise ValueError(f"Summary verdict or count mismatch: {name}")
        for engine in ("lean", "native", "katch"):
            median = statistics.median(int(indexed[name, i][engine + "_ns"]) for i in range(samples))
            if float(row[engine + "_median_ns"]) != median:
                raise ValueError(f"Summary median mismatch: {name}, {engine}")
    return len(rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check-sources", action="store_true")
    parser.add_argument("directories", nargs="*", type=Path)
    args = parser.parse_args()
    for directory in args.directories or [HERE / "results-three-way", HERE / "results-heldout-three-way"]:
        print(f"{directory}: {audit(directory, args.check_sources)} observations verified")
