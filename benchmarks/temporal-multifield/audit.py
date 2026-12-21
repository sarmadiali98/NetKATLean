"""Audit saved multi-field Temporal NetKAT evidence without native tools."""
import argparse
import csv
import hashlib
import json
from pathlib import Path

from cases import accepts, cases
from run import ROOT, native_accepts, native_input, parse_rules

HERE = Path(__file__).resolve().parent


def audit(directory: Path, check_sources: bool = False) -> int:
    manifest = json.loads((directory / "manifest.json").read_text())
    if check_sources:
        for name, digest in manifest["sources_sha256"].items():
            if hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != digest:
                raise ValueError(f"Source hash mismatch: {name}")
    with (directory / "summary.csv").open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    with (directory / "lean.csv").open(newline="") as stream:
        lean = list(csv.DictReader(stream))
    native = [json.loads(line) for line in (directory / "native.jsonl").read_text().splitlines()]
    names = [n for n, _, _ in cases()]
    if any([r["case"] for r in group] != names for group in (rows, lean, native)):
        raise ValueError("Case sequence mismatch")
    mismatches = []
    for (name, policy, initial), row, lr, record in zip(cases(), rows, lean, native):
        if record["input"] != native_input(policy) or "[Parse Error]" in record["stdout"]:
            raise ValueError(f"Invalid native input or output: {name}")
        expected = str(accepts(policy, initial)).lower()
        native_result = str(native_accepts(parse_rules(record["rules"]), initial)).lower()
        if (row["accepted"], row["lean"], row["native"]) != (expected, lr["accepted"], native_result):
            raise ValueError(f"Recorded verdict mismatch: {name}")
        if row["lean_checker_ns"] != lr["checker_ns"]:
            raise ValueError(f"Lean time mismatch: {name}")
        if min(int(row["lean_checker_ns"]), int(row["native_compile_ns"])) < 0:
            raise ValueError(f"Negative time: {name}")
        if expected != lr["accepted"] or expected != native_result:
            mismatches.append(name)
    if mismatches != manifest["mismatches"]:
        raise ValueError("Mismatch ledger differs")
    if mismatches:
        raise ValueError(f"Verdict disagreements: {mismatches}")
    return len(rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check-sources", action="store_true")
    parser.add_argument("directories", nargs="*", type=Path)
    args = parser.parse_args()
    for directory in args.directories or sorted(HERE.glob("results-*-cpu4")):
        print(f"{directory}: {audit(directory, args.check_sources)} cases verified")
