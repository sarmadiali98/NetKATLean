"""Measure Temporal representation scaling on CPU 4 without time limits."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BINARY = ROOT / "lean/.lake/build/bin/netkat-temporal-scaling-bench"
CASES = ("one", "two", "three", "previous", "nested", "previous-miss", "loop")


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    rows = []
    with tempfile.TemporaryDirectory(prefix="temporal-scaling-") as tmp:
        rss = Path(tmp) / "rss"
        for name in CASES:
            for mode in ("baseline", "shared"):
                process = subprocess.run(
                    ["/usr/bin/time", "-f", "%M", "-o", str(rss), "taskset", "-c", "4",
                     str(BINARY), name, mode], capture_output=True, text=True, check=True)
                case, actual_mode, width, nodes, compile_ns, check_ns, verdict = process.stdout.strip().split(",")
                if (case, actual_mode) != (name, mode):
                    raise ValueError("Unexpected case")
                rows.append(dict(case=case, mode=mode, width=int(width), nodes=int(nodes),
                                 compile_ns=int(compile_ns), check_ns=int(check_ns),
                                 safe=verdict, peak_rss_kib=int(rss.read_text().strip())))
                print(f"{name} {mode} complete", flush=True)
                with (out / "observations.csv").open("w", newline="") as stream:
                    writer = csv.DictWriter(stream, fieldnames=rows[0].keys())
                    writer.writeheader()
                    writer.writerows(rows)
    manifest = dict(cpu=4, samples=1, binary_sha256=sha(BINARY),
        source_sha256=sha(ROOT / "lean/DyNetKAT/BenchmarkTemporalScaling.lean"),
        runner_sha256=sha(Path(__file__)), observations_sha256=sha(out / "observations.csv"),
        limitations="Peak RSS covers the whole process including syntax counting and checking. No reachable-state counts.")
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
