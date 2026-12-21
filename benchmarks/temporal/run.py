"""Run and audit the finite temporal checker microbenchmarks on one CPU."""
import argparse
import csv
import hashlib
import io
import json
import platform
import resource
import statistics
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
EXPECTED = {
    "current": True,
    "previous": True,
    "ever": True,
    "missing-waypoint": False,
    "previous-two-fields": True,
}

HELD_OUT = {
    "flip-previous": True,
    "flip-nested": True,
    "flip-conjunction": True,
    "flip-loop-ever": True,
    "flip-loop-missing": False,
    "swap-previous": True,
    "swap-initial": False,
}


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    parser.add_argument("--cpu", type=int, default=4)
    parser.add_argument("--samples", type=int, default=3)
    parser.add_argument("--stack-kib", type=int, help="set the process stack soft limit for this run")
    parser.add_argument("--suite", choices=("initial", "held-out"), default="initial")
    parser.add_argument("--mode", choices=("field", "enumerated", "full-write", "sparse"), default="field")
    parser.add_argument("--binary", type=Path, default=ROOT / "lean/.lake/build/bin/netkat-temporal-bench")
    parser.add_argument("--source-manifest", type=Path)
    args = parser.parse_args()
    if args.samples < 1:
        parser.error("--samples must be positive")
    if args.stack_kib is not None:
        if args.stack_kib < 1:
            parser.error("--stack-kib must be positive")
        _, hard = resource.getrlimit(resource.RLIMIT_STACK)
        resource.setrlimit(resource.RLIMIT_STACK, (args.stack_kib * 1024, hard))
    binary = args.binary.resolve()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    command = ["taskset", "-c", str(args.cpu), str(binary), str(args.samples), args.mode, args.suite]
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode:
        (output / "partial.stdout").write_text(result.stdout)
        (output / "failure.stderr").write_text(result.stderr)
        raise RuntimeError(f"Benchmark exited {result.returncode}; diagnostics in {output}")
    rows = list(csv.DictReader(io.StringIO(result.stdout)))
    seen = set()
    expected = EXPECTED if args.suite == "initial" else HELD_OUT
    times = {name: [] for name in expected}
    for row in rows:
        name, sample = row["case"], int(row["sample"])
        if name not in expected or row["verdict"] != str(expected[name]).lower():
            raise ValueError(f"Unexpected verdict: {row}")
        if (name, sample) in seen or not 0 <= sample < args.samples:
            raise ValueError(f"Invalid sample: {row}")
        seen.add((name, sample))
        times[name].append(int(row["checker_ns"]))
    if len(seen) != len(expected) * args.samples:
        raise ValueError("Missing samples")
    sources = sorted((ROOT / "packages/NetKATLean/NetKATLean/Temporal").glob("*.lean"))
    sources.append(ROOT / "lean/DyNetKAT/BenchmarkTemporal.lean")
    shared_sources = sorted(
        path for directory in ("Core", "Full")
        for path in (ROOT / "packages/NetKATLean/NetKATLean" / directory).glob("*.lean")
    )
    manifest = {
        "command": command,
        "platform": platform.platform(),
        "stack_limit_bytes": resource.getrlimit(resource.RLIMIT_STACK)[0],
        "suite": args.suite,
        "mode": args.mode,
        "revision": subprocess.check_output(
            ["git", "rev-parse", "HEAD"], cwd=ROOT, text=True
        ).strip(),
        "binary_sha256": sha256(binary),
        "sources_sha256": {str(p.relative_to(ROOT)): sha256(p) for p in sources},
        "shared_sources_sha256": {str(p.relative_to(ROOT)): sha256(p) for p in shared_sources},
        "timing": "checker only, including compilation to NetKAT; no timeout",
        "reference_comparison": False,
    }
    if args.source_manifest:
        prior = json.loads(args.source_manifest.read_text())
        if prior["binary_sha256"] != manifest["binary_sha256"]:
            raise ValueError("Source manifest does not match binary")
        manifest["sources_sha256"] = prior["sources_sha256"]
        manifest["revision"] = prior["revision"]
    (output / "observations.csv").write_text(result.stdout)
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    with (output / "summary.csv").open("w", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["case", "samples", "median_ns"])
        for name, values in times.items():
            writer.writerow([name, len(values), statistics.median(values)])


if __name__ == "__main__":
    main()
