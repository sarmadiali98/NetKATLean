"""Audit Temporal scaling ledgers and their source snapshots."""
import csv
import hashlib
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> None:
    for name in ("cpu4-initial", "cpu4-repeat", "cpu4-final", "cpu4-final-repeat"):
        folder = HERE / name
        manifest = json.loads((folder / "manifest.json").read_text())
        old = name in ("cpu4-initial", "cpu4-repeat")
        source = HERE / "source-v1/BenchmarkTemporalScaling.lean" if old else ROOT / "lean/DyNetKAT/BenchmarkTemporalScaling.lean"
        runner = HERE / "source-v1/run.py" if old else HERE / "run.py"
        if (manifest["cpu"] != 4 or manifest["samples"] != 1 or
                sha(source) != manifest["source_sha256"] or sha(runner) != manifest["runner_sha256"] or
                sha(folder / "observations.csv") != manifest["observations_sha256"]):
            raise ValueError(f"{name}: manifest mismatch")
        with (folder / "observations.csv").open(newline="") as stream:
            rows = list(csv.DictReader(stream))
        cases = ["one", "two", "three", "previous"] + ([] if old else ["nested"]) + ["previous-miss", "loop"]
        if [(r["case"], r["mode"]) for r in rows] != [(c, m) for c in cases for m in ("baseline", "shared")]:
            raise ValueError(f"{name}: missing or reordered cases")
        for i in range(0, len(rows), 2):
            a, b = rows[i:i+2]
            if a["safe"] != b["safe"] or any(int(r[k]) <= 0 for r in (a, b)
                                              for k in ("width", "nodes", "compile_ns", "check_ns", "peak_rss_kib")):
                raise ValueError(f"{name}: invalid observation")
    print("Temporal scaling: four ledgers and source snapshots verified")


if __name__ == "__main__":
    main()
