#!/usr/bin/env python3
"""Verify the profiling verdicts and group sampled and breakpoint stacks."""

import argparse
from collections import Counter
import csv
import gzip
import hashlib
import json
from pathlib import Path
import subprocess

CASES = {
    "matrix-16-reorder": 1100,
    "matrix-16-missing": 1200,
    "fuzz100k-214": 600,
    "fuzz100k-144": 650,
    "fuzz100k-209": 1100,
    "fuzz100k-199-erase-dup": 9000,
    "fuzz100k-144-erase-dup": 9000,
}


def phase(frames: list[str]) -> str:
    def has(*parts: str) -> bool:
        return any(part in frame for frame in frames for part in parts)

    if not has("_Full_regionControlCheck"):
        return "outside_region_control"
    if has("_SilentSquare_power"):
        return "matrix_squaring"
    if has("_Full_prefersSquaringFrom"):
        return "closure_selection"
    if has("_Full_baseMatrix"):
        return "matrix_construction"
    if has("_Full_applyClosed"):
        return "matrix_application"
    if has("_Full_applyFrontierMemo", "_RegionSearch_exploreMemo"):
        if has("_Full_mergeSuccessors", "_Full_groupRelations"):
            return "silent_frontier_grouping"
        if has("_RegionSearch_memoStep", "_RegionSearch_memoImage"):
            return "silent_frontier_successors"
        if has("_RegionSearch_noveltyUsing", "_Full_lookupVisited"):
            return "silent_frontier_novelty"
        return "other_silent_frontier"
    if "l_DyNetKAT_NetKAT_Full_prepareSilentRelations" in frames:
        return "other_silent_setup"
    if has("_Full_regions", "_Full_partitionTransitions"):
        return "snapshot_partition"
    if has("_Full_agreesAt", "_SPP_diagonalRegion"):
        return "final_packet_comparison"
    if has("_RegionSearch_atKey", "_RegionSearch_novelty"):
        return "outer_novelty"
    if has("_Full_dupRelations", "_Full_rawDupRelations", "_Full_acceptingRelation"):
        return "plan_relations"
    return "other_region_control"


def read_trials(path: Path, expected: bool, count: int) -> None:
    with path.open(newline="") as stream:
        rows = list(csv.reader(stream))
    if len(rows) != count:
        raise ValueError(f"{path}: expected {count} verdicts, got {len(rows)}")
    for verdict, parse_ns, check_ns in rows:
        if verdict != str(expected).lower() or min(int(parse_ns), int(check_ns)) < 0:
            raise ValueError(f"{path}: invalid trial")


def write_table(path: Path, header: tuple[str, ...], rows: list[tuple]) -> None:
    with path.open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(header)
        writer.writerows(rows)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("scratch", type=Path)
    parser.add_argument("binary", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    baseline = json.loads((args.baseline / "manifest.json").read_text())
    executable = hashlib.sha256(args.binary.read_bytes()).hexdigest()
    if executable != baseline["lean_executable_sha256"] or baseline["cpu"] != 4:
        raise ValueError("Binary or CPU differs from archived baseline")
    locked = {case["case"]: case for case in baseline["workload"]}
    stack_counts = []
    call_counts = []
    for name, count in CASES.items():
        case = locked[name]
        data = (args.baseline / "inputs" / f"{name}.postfix").read_bytes()
        if hashlib.sha256(data).hexdigest() != case["sha256"]:
            raise ValueError(f"Input hash differs from baseline: {name}")
        read_trials(args.scratch / f"{name}.trials.csv", case["expected"], count)
        read_trials(args.scratch / f"{name}.count-trial.csv", case["expected"], 1)
        for kind in ("stacks", "calls"):
            data = (args.scratch / f"{name}.{kind}.jsonl").read_bytes()
            records = [json.loads(line) for line in data.splitlines()]
            if kind == "stacks":
                if [row["sample"] for row in records] != list(range(1, 321)):
                    raise ValueError(f"Missing stack samples: {name}")
                counts = Counter(phase(row["frames"]) for row in records)
                stack_counts.extend((name, stage, n) for stage, n in sorted(counts.items()))
            else:
                counts = Counter((row["event"], phase(row["frames"])) for row in records)
                call_counts.extend((name, event, stage, n) for (event, stage), n in sorted(counts.items()))
            (args.out / f"{name}.{kind}.jsonl.gz").write_bytes(gzip.compress(data, mtime=0))
    write_table(args.out / "stack-counts.csv", ("case", "phase", "samples"), stack_counts)
    write_table(args.out / "call-counts.csv", ("case", "event", "phase", "calls"), call_counts)
    manifest = {
        "cpu": 4,
        "debugger": "GDB",
        "gdb_version": subprocess.check_output(["gdb", "--version"], text=True).splitlines()[0],
        "lean_executable_sha256": executable,
        "baseline_manifest_sha256": hashlib.sha256((args.baseline / "manifest.json").read_bytes()).hexdigest(),
        "cases": [
            dict(locked[name], sampled_checks=count, stack_samples=320, breakpoint_checks=1)
            for name, count in CASES.items()
        ],
    }
    (args.out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"Verified {sum(CASES.values())} sampled-check verdicts and {len(CASES)} breakpoint-check verdicts")


if __name__ == "__main__":
    main()
