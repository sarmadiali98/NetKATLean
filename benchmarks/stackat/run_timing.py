"""Compare the certified stack-free fragment with the pinned PLDI artifact."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import platform
import statistics
import subprocess
import urllib.request

from compare import SHA256, URL, native_expr
from timing_cases import EXPECTED, TIMING_CASES

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
BINARY = ROOT / "lean/.lake/build/bin/stackat-bench"


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--artifact", type=Path, help="local copy of the pinned HTML")
    parser.add_argument("--native-first", action="store_true")
    parser.add_argument("--cpu", type=int, default=4)
    parser.add_argument("--warmup", type=int, default=20)
    parser.add_argument("--samples", type=int, default=15)
    args = parser.parse_args()
    if args.warmup < 0 or args.samples < 1:
        parser.error("invalid warmup or sample count")
    if args.artifact:
        artifact = args.artifact.read_bytes()
    else:
        with urllib.request.urlopen(URL) as response:
            artifact = response.read()
    if digest(artifact) != SHA256:
        raise ValueError("StacKAT artifact hash mismatch")
    subprocess.run(["python3", str(HERE / "generate_timing.py"), "--check"], check=True)
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    # The artifact is used unchanged and is not redistributed with results.
    import tempfile
    with tempfile.TemporaryDirectory(prefix="stackat-timing-") as directory:
        html = Path(directory) / "stackatv1.html"
        html.write_bytes(artifact)
        prefix = ["taskset", "-c", str(args.cpu)]
        lean_cmd = prefix + [str(BINARY), str(args.warmup), str(args.samples)]
        native_cmd = prefix + ["node", str(HERE / "native_timing.js"), str(html)]
        request = dict(cases=[(name, native_expr(a), native_expr(b))
                              for name, a, b in TIMING_CASES],
                       warmup=args.warmup, samples=args.samples)
        def run_native():
            return json.loads(subprocess.check_output(
                native_cmd, input=json.dumps(request), text=True))

        if args.native_first:
            native = run_native()
            lean = subprocess.check_output(lean_cmd, text=True)
        else:
            lean = subprocess.check_output(lean_cmd, text=True)
            native = run_native()
    import io
    lean_rows = list(csv.DictReader(io.StringIO(lean)))
    expected = {(name, i) for name, _, _ in TIMING_CASES for i in range(args.samples)}
    lean_map = {(r["case"], int(r["sample"])): r for r in lean_rows}
    native_map = {(r["case"], r["sample"]): r for r in native}
    if (set(lean_map) != expected or set(native_map) != expected
            or len(lean_rows) != len(expected) or len(native) != len(expected)):
        raise ValueError("Missing or duplicate observations")
    rows = []
    for key in sorted(expected):
        l, n = lean_map[key], native_map[key]
        if n["verdict"] != EXPECTED[key[0]] or l["verdict"] != str(n["verdict"]).lower():
            raise ValueError(f"Verdict mismatch: {key}: {l['verdict']} vs {n['verdict']}")
        rows.append(dict(case=key[0], sample=key[1], verdict=l["verdict"],
                         lean_ns=int(l["checker_ns"]), native_ns=n["checker_ns"],
                         native_parse_ns=n["parse_ns"]))
    with (out / "observations.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    with (out / "summary.csv").open("w", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["case", "verdict", "samples", "lean_median_ns",
                         "native_median_ns", "native_over_lean"])
        for name, _, _ in TIMING_CASES:
            case = [r for r in rows if r["case"] == name]
            l = statistics.median(r["lean_ns"] for r in case)
            n = statistics.median(r["native_ns"] for r in case)
            writer.writerow([name, case[0]["verdict"], len(case), l, n, n / l])
    sources = [HERE / name for name in ("compare.py", "timing_cases.py", "generate_timing.py",
                                        "native_timing.js", "run_timing.py")]
    sources += [ROOT / "lean/DyNetKAT/BenchmarkStackat.lean"]
    shared = sorted(path for directory in ("Core", "StacKAT")
                    for path in (ROOT / "packages/NetKATLean/NetKATLean" / directory).glob("*.lean"))
    manifest = dict(cpu=args.cpu, warmup=args.warmup, samples=args.samples,
                    order=["native", "lean"] if args.native_first else ["lean", "native"],
                    shared_sources_sha256={str(p.relative_to(ROOT)): digest(p.read_bytes()) for p in shared},
                    artifact_url=URL, artifact_sha256=SHA256,
                    binary_sha256=digest(BINARY.read_bytes()),
                    sources_sha256={str(p.relative_to(ROOT)): digest(p.read_bytes()) for p in sources},
                    platform=platform.platform(),
                    node=subprocess.check_output(["node", "--version"], text=True).strip(),
                    lean_command=lean_cmd, native_command=native_cmd,
                    protocol="Sequential engines; checker only. Native computes LGE "
                             "with witnesses, Lean returns Boolean equivalence. Native AST "
                             "interning persists across warmups and samples. Parsing excluded.")
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
