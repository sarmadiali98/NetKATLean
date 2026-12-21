"""Audit saved native temporal comparisons without running either engine."""
import argparse
import csv
import hashlib
import json
from pathlib import Path

from cases import accepts as source_accepts, cases, heldout_cases
from rules import accepts as native_accepts, parse_rules
from run import policy

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent


def audit(directory: Path, check_sources: bool = False) -> int:
    manifest = json.loads((directory / "manifest.json").read_text())
    suite = manifest["suite"]
    if suite not in ("initial", "held-out"):
        raise ValueError("Unknown suite")
    if check_sources:
        for name, digest in manifest["sources_sha256"].items():
            if hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != digest:
                raise ValueError(f"Source hash mismatch: {name}")
    corpus = heldout_cases() if suite == "held-out" else cases()
    with (directory / "summary.csv").open(newline="") as stream:
        summary = list(csv.DictReader(stream))
    with (directory / "lean.csv").open(newline="") as stream:
        lean = list(csv.DictReader(stream))
    native = [json.loads(line) for line in (directory / "native.jsonl").read_text().splitlines()]
    if [r["case"] for r in summary] != [name for name, _, _ in corpus]:
        raise ValueError("Summary case mismatch")
    if [r["case"] for r in lean] != [name for name, _, _ in corpus]:
        raise ValueError("Lean case mismatch")
    if [r["case"] for r in native] != [name for name, _, _ in corpus]:
        raise ValueError("Native case mismatch")
    mismatches = []
    from run import needs_history
    for (name, p, initial), row, lr, record in zip(corpus, summary, lean, native):
        suffix = ";pt<-accept" if needs_history(p) else ";dup;pt<-accept"
        if record["input"] != f"({policy(p)}){suffix}\n":
            raise ValueError(f"Native input mismatch: {name}")
        stdout = record["stdout"]
        if "[Parse Error]" in stdout:
            raise ValueError(f"Native parse error: {name}")
        result = native_accepts(parse_rules(record["rules"]), initial)
        expected = source_accepts(p, initial)
        if row["initial"] != str(initial) or row["accepted"] != str(expected).lower():
            raise ValueError(f"Source verdict mismatch: {name}")
        if lr["accepted"] != row["accepted"] or lr["checker_ns"] != row["lean_checker_ns"]:
            raise ValueError(f"Lean result mismatch: {name}")
        if row["native_accepted"] != str(result).lower():
            raise ValueError(f"Native result mismatch: {name}")
        probe = record["probe"].strip()
        if probe not in ("true", "false") or row["automaton_accepted"] != probe:
            raise ValueError(f"Automaton result mismatch: {name}")
        if result != expected or (probe == "true") != expected:
            mismatches.append(name)
        if min(int(row["lean_checker_ns"]), int(row["native_compile_ns"])) < 0:
            raise ValueError(f"Negative time: {name}")
    if mismatches != manifest["mismatches"]:
        raise ValueError("Mismatch ledger differs")
    if mismatches:
        raise ValueError(f"Native disagreements: {mismatches}")
    return len(corpus)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check-sources", action="store_true")
    parser.add_argument("directories", nargs="*", type=Path)
    args = parser.parse_args()
    for directory in args.directories or sorted(HERE.glob("results-*-cpu4")):
        print(f"{directory}: {audit(directory, args.check_sources)} cases verified")
