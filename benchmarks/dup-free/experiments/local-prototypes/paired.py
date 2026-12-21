"""Pair native checker binaries on hash-locked dup-free inputs."""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import pathlib
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[4]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("inputs", type=pathlib.Path)
    parser.add_argument("baseline", type=pathlib.Path)
    parser.add_argument("candidate", type=pathlib.Path)
    parser.add_argument("output", type=pathlib.Path)
    parser.add_argument("--cases", nargs="+", required=True)
    args = parser.parse_args()
    lock = json.loads((ROOT / "benchmarks/dup-free/results/spp-frozen-384/corpus.json")
                      .read_text())["cases"]
    for name in args.cases:
        digest = hashlib.sha256((args.inputs / f"{name}.postfix").read_bytes()).hexdigest()
        if digest != lock[name]["sha256"]:
            raise ValueError(f"Input hash mismatch: {name}")
    with args.output.open("w", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["case", "round", "engine", "sample", "verdict", "parse_ns", "check_ns"])
        for rnd in range(3):
            for name in args.cases:
                order = [("baseline", args.baseline), ("candidate", args.candidate)]
                if rnd % 2:
                    order.reverse()
                for engine, binary in order:
                    output = subprocess.check_output(
                        ["taskset", "-c", "4", str(binary.resolve()),
                         str((args.inputs / f"{name}.postfix").resolve()), "3"], text=True,
                    )
                    lines = output.splitlines()
                    if len(lines) != 3:
                        raise ValueError(f"Unexpected sample count: {name}")
                    for sample, line in enumerate(lines):
                        verdict, parse_ns, check_ns = line.split(",")
                        if verdict != str(lock[name]["expected"]).lower():
                            raise ValueError(f"Verdict mismatch: {name} {verdict}")
                        writer.writerow([name, rnd, engine, sample, verdict, parse_ns, check_ns])
                    stream.flush()


if __name__ == "__main__":
    main()
