#!/usr/bin/env python3
"""Validate and summarize the CPU 4 remaining-loss profile."""
import collections
import csv
import gzip
import hashlib
import json
from pathlib import Path
import subprocess
import sys

CASES = {"fuzz100k-214": 600, "matrix-16-reorder": 1100, "matrix-16-missing": 1200}


def has(frames: list[str], *parts: str) -> bool:
    return any(part in frame for frame in frames for part in parts)


def phase(frames: list[str]) -> str:
    for label, parts in (
        ("matrix_power", ("_SilentSquare_power",)),
        ("base_matrix", ("_Full_baseMatrix",)),
        ("selector", ("_Full_prefersIndexedSquaring", "_Full_indexedAdjacencyClosed")),
        ("apply_closed", ("_Full_applyClosed",)),
        ("snapshot_partition", ("_Full_partitionTransitions", "_Full_regionsMemo")),
        ("final_comparison", ("_Full_agreesAt", "_SPP_diagonalRegion")),
        ("silent_frontier", ("_Full_applyFrontierMemo", "_RegionSearch_exploreMemo")),
        ("other_silent_setup", ("_Full_prepareSilentRelations",)),
    ):
        if has(frames, *parts):
            return label
    return "other"


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> None:
    scratch, binary, out = map(Path, sys.argv[1:])
    base = Path(__file__).resolve().parents[1] / "cpu4"
    baseline = json.loads((base / "manifest.json").read_text())
    reference = json.loads((out / "source-manifest.json").read_text())
    if sha(binary) != reference["lean_executable_sha256"] or reference["cpu"] != 4:
        raise ValueError("Unexpected binary or CPU")
    locked = {c["case"]: c for c in baseline["workload"]}
    phases, nested, calls = [], [], []
    for case, count in CASES.items():
        spec = locked[case]
        if sha(base / "inputs" / (case + ".postfix")) != spec["sha256"]:
            raise ValueError("Input hash mismatch: " + case)
        for suffix, n in (("trials.csv", count), ("count-trial.csv", 1)):
            with (scratch / (case + "." + suffix)).open() as f:
                rows = list(csv.reader(f))
            if len(rows) != n or any(v != str(spec["expected"]).lower() or min(int(p), int(c)) < 0
                                     for v, p, c in rows):
                raise ValueError("Invalid trials: " + case)
        for kind in ("stacks", "calls"):
            data = (scratch / (case + "." + kind + ".jsonl")).read_bytes()
            records = [json.loads(line) for line in data.splitlines()]
            if kind == "stacks":
                if [r["sample"] for r in records] != list(range(1, 321)):
                    raise ValueError("Invalid samples")
                counts = collections.Counter(phase(r["frames"]) for r in records)
                phases.extend((case, k, v) for k, v in sorted(counts.items()))
                probes = {"composition": "_SPP_composeSparse", "image": "_RegionSearch_image",
                          "combine": "_SPP_regionCombine", "insert": "_Full_insertDiagram",
                          "union": "_Full_unionDiagram", "novelty": "_RegionSearch_novelty",
                          "merge": "_Full_mergeSuccessors", "times": "_SPP_timesWithRoot"}
                for stage in counts:
                    selected = [r["frames"] for r in records if phase(r["frames"]) == stage]
                    for label, part in probes.items():
                        n = sum(has(r, part) for r in selected)
                        if n:
                            nested.append((case, stage, label, n))
            else:
                counts = collections.Counter(r["event"] for r in records)
                calls.extend((case, k, v) for k, v in sorted(counts.items()))
            (out / (case + "." + kind + ".jsonl.gz")).write_bytes(gzip.compress(data, mtime=0))
    for name, header, rows in (("phases.csv", ("case", "phase", "samples"), phases),
                               ("nested.csv", ("case", "phase", "frame", "samples"), nested),
                               ("calls.csv", ("case", "event", "calls"), calls)):
        with (out / name).open("w", newline="") as f:
            w = csv.writer(f, lineterminator="\n")
            w.writerow(header)
            w.writerows(rows)
    manifest = {"cpu": 4, "samples_per_case": 320, "sampled_checks": sum(CASES.values()),
                "breakpoint_checks": len(CASES), "binary_sha256": sha(binary),
                "input_cases": [locked[c] for c in CASES],
                "source_manifest_sha256": sha(out / "source-manifest.json"),
                "input_manifest_sha256": sha(base / "manifest.json"),
                "gdb": subprocess.check_output(["gdb", "--version"], text=True).splitlines()[0]}
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print("Validated 2,903 verdicts and 960 sampled stacks")


if __name__ == "__main__":
    main()
