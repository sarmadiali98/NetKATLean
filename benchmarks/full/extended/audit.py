#!/usr/bin/env python3
"""Check the extended corpus lock, replay evidence, and optional Lean paths."""

import argparse
from collections import defaultdict
import csv
import hashlib
import json
from pathlib import Path
import statistics
import subprocess

HERE = Path(__file__).resolve().parent


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open(newline="") as stream:
        return list(csv.DictReader(stream))


def require(ok: bool, message: str) -> None:
    if not ok:
        raise ValueError(message)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("results", type=Path)
    parser.add_argument("--binary", type=Path, help="Recheck the recorded paths with this Lean executable")
    args = parser.parse_args()
    lock = json.loads((HERE / "corpus.json").read_text())
    manifest = json.loads((args.results / "manifest.json").read_text())
    locked = {case["case"]: case for case in lock["workload"]}
    require(manifest["katch_commit"] == lock["katch_commit"], "Unexpected KATch revision")
    require(manifest["workload"] == [
        {key: value for key, value in case.items() if key != "paths"}
        for case in lock["workload"]
    ], "Workload differs from corpus lock")

    engines = manifest["engines"]
    samples = manifest["samples_per_engine_case"]
    require(set(engines) >= {"reference", "symbolic", "katch", "regions"}, "Missing engines")
    require(samples > 0 and manifest["warmup_per_case_katch"] > 0, "Invalid sampling protocol")
    groups: dict[tuple[str, str], dict[int, int]] = defaultdict(dict)
    for row in read_csv(args.results / "observations.csv"):
        case, engine = row["case"], row["engine"]
        group = groups[case, engine]
        sample = int(row["sample"])
        require(sample not in group and engine in engines, f"Unexpected sample: {row}")
        require(row["verdict"] == str(locked[case]["expected"]).lower(), f"Wrong verdict: {case}")
        require(row["source"] == locked[case]["source"] and int(row["parse_ns"]) >= 0, f"Invalid observation: {row}")
        group[sample] = int(row["check_ns"])
        require(group[sample] >= 0, f"Invalid checker time: {row}")

    summary = read_csv(args.results / "summary.csv")
    require([row["case"] for row in summary] == list(locked), "Unexpected summary cases")
    for row in summary:
        case = row["case"]
        require(row["source"] == locked[case]["source"], f"Wrong summary source: {case}")
        require(row["equivalent"] == str(locked[case]["expected"]), f"Wrong summary verdict: {case}")
        for engine in engines:
            group = groups[case, engine]
            require(set(group) == set(range(1, samples + 1)), f"Missing samples: {case}/{engine}")
            require(statistics.median(group.values()) == int(row[f"{engine}_median_ns"]),
                    f"Wrong median: {case}/{engine}")

    routes = [{"case": case, "paths": entry["paths"]} for case, entry in locked.items()]
    for case, entry in locked.items():
        path = args.results / "inputs" / f"{case}.postfix"
        require(digest(path) == entry["sha256"], f"Wrong input hash: {path}")
    if args.binary:
        binary = args.binary.resolve()
        require(digest(binary) == manifest["lean_executable_sha256"], "Lean executable differs from run")
        for row in routes:
            path = args.results / "inputs" / f"{row['case']}.postfix"
            observed = subprocess.check_output([binary, "paths", path, "1"], text=True).strip()
            require(observed == row["paths"], f"Path differs from lock: {row['case']} is {observed}")
        with (args.results / "paths.csv").open("w", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=["case", "paths"], lineterminator="\n")
            writer.writeheader()
            writer.writerows(routes)
    require(read_csv(args.results / "paths.csv") == routes, "Recorded paths differ from lock")
    matrix = sum(row["paths"] == "matrix,matrix" for row in routes)
    print(f"Verified {len(locked)} cases, {len(groups) * samples} observations, and {matrix} matrix pairs")


if __name__ == "__main__":
    main()
