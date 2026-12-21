"""Compare Lean, native StacKAT and KATch on the guarded stack-free fragment."""
import argparse
import csv
import hashlib
import io
import json
from pathlib import Path
import platform
import statistics
import subprocess
import tempfile
import urllib.request

from compare import SHA256, URL, native_expr
from timing_cases import EXPECTED, TIMING_CASES
from heldout_cases import HELDOUT, HELDOUT_EXPECTED

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
PIN = "c47e7419c5b78f48361faeeaadfbe56b430eb224"
LEAN = ROOT / "lean/.lake/build/bin/stackat-bench"
DOMAIN = "test:0:0 test:0:1 union test:0:2 union"


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def postfix(expr: list) -> str:
    op, *args = expr
    if op in ("zero", "one"):
        return op
    if op in ("test", "assign"):
        return f"{'test' if op == 'test' else 'set'}:0:{args[0]}"
    return " ".join([*(postfix(arg) for arg in args), op])


def native_guarded(expr: list) -> str:
    return f"((f==0) + (f==1) + (f==2)) ({native_expr(expr)})"


def guarded(expr: list) -> str:
    return f"{DOMAIN} {postfix(expr)} seq"


def csv_rows(text: str) -> list[dict]:
    return list(csv.DictReader(io.StringIO(text)))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--katch-source", type=Path, required=True)
    parser.add_argument("--jar", type=Path, required=True)
    parser.add_argument("--artifact", type=Path)
    parser.add_argument("--suite", choices=("initial", "held-out"), default="initial")
    parser.add_argument("--cpu", type=int, default=4)
    parser.add_argument("--warmup", type=int, default=64)
    parser.add_argument("--samples", type=int, default=15)
    args = parser.parse_args()
    if args.warmup < 0 or args.samples < 1:
        parser.error("invalid warmup or sample count")
    git = ["git", "-C", str(args.katch_source.resolve())]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != PIN:
        parser.error(f"KATch source must be at {PIN}")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"],
                               text=True).strip():
        parser.error("KATch tracked source is modified")
    if args.artifact:
        artifact = args.artifact.read_bytes()
    else:
        with urllib.request.urlopen(URL) as response:
            artifact = response.read()
    if digest(artifact) != SHA256:
        raise ValueError("StacKAT artifact hash mismatch")
    held_out = args.suite == "held-out"
    cases = HELDOUT if held_out else TIMING_CASES
    expected_verdicts = HELDOUT_EXPECTED if held_out else EXPECTED
    binary = ROOT / "lean/.lake/build/bin/stackat-heldout-bench" if held_out else LEAN
    subprocess.run(["python3", str(HERE / "generate_timing.py"), "--check"] +
                   (["--held-out"] if held_out else []), check=True)
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    inputs = "".join(f"{name}\t{guarded(a)}\t{guarded(b)}\n" for name, a, b in cases)
    (out / "inputs.tsv").write_text(inputs)
    prefix = ["taskset", "-c", str(args.cpu)]
    lean_cmd = prefix + [str(binary), str(args.warmup), str(args.samples)]
    katch_cmd = prefix + ["java", "-Xms256m", "-Xmx4g", "-Xss10m",
                          "-XX:ActiveProcessorCount=1", "-cp", str(args.jar.resolve()),
                          "nkpl.StacKATKatchBenchmark", str(out / "inputs.tsv"),
                          str(args.warmup), str(args.samples)]
    with tempfile.TemporaryDirectory(prefix="stackat-native-") as directory:
        html = Path(directory) / "stackatv1.html"
        html.write_bytes(artifact)
        native_cmd = prefix + ["node", str(HERE / "native_timing.js"), str(html)]
        request = dict(cases=[(name, native_guarded(a), native_guarded(b))
                              for name, a, b in cases],
                       warmup=args.warmup, samples=args.samples)
        lean = csv_rows(subprocess.check_output(lean_cmd, text=True))
        native = json.loads(subprocess.check_output(native_cmd, input=json.dumps(request), text=True))
        katch = csv_rows(subprocess.check_output(katch_cmd, text=True))
    def index(rows):
        result = {(row["case"], int(row["sample"])): row for row in rows}
        expected = {(name, i) for name, _, _ in cases for i in range(args.samples)}
        if set(result) != expected or len(rows) != len(expected):
            raise ValueError("Missing or duplicate observations")
        return result
    l, n, k = index(lean), index(native), index(katch)
    rows = []
    for key in sorted(l):
        verdict = str(expected_verdicts[key[0]]).lower()
        if l[key]["verdict"] != verdict or str(n[key]["verdict"]).lower() != verdict or k[key]["verdict"] != verdict:
            raise ValueError(f"Verdict disagreement: {key}")
        rows.append(dict(case=key[0], sample=key[1], verdict=verdict,
                         lean_ns=int(l[key]["checker_ns"]), native_ns=n[key]["checker_ns"],
                         katch_ns=int(k[key]["checker_ns"]), native_parse_ns=n[key]["parse_ns"],
                         katch_parse_ns=int(k[key]["parse_ns"])))
    with (out / "observations.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    with (out / "summary.csv").open("w", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["case", "verdict", "samples", "lean_median_ns", "native_median_ns", "katch_median_ns"])
        for name, _, _ in cases:
            group = [r for r in rows if r["case"] == name]
            writer.writerow([name, group[0]["verdict"], len(group),
                             *(statistics.median(r[col] for r in group)
                               for col in ("lean_ns", "native_ns", "katch_ns"))])
    sources = [HERE / name for name in ("compare.py", "timing_cases.py", "generate_timing.py",
               "native_timing.js", "run_katch.py", "StacKATKatchBenchmark.scala", "heldout_cases.py")]
    sources += [ROOT / ("lean/DyNetKAT/BenchmarkStackatHeldOut.lean" if held_out
                        else "lean/DyNetKAT/BenchmarkStackat.lean")]
    shared = sorted(path for directory in ("Core", "StacKAT")
                    for path in (ROOT / "packages/NetKATLean/NetKATLean" / directory).glob("*.lean"))
    manifest = dict(katch_revision=PIN, katch_jar_sha256=digest(args.jar.read_bytes()),
                    suite=args.suite, artifact_url=URL, artifact_sha256=SHA256, lean_binary_sha256=digest(binary.read_bytes()),
                    inputs_sha256=digest(inputs.encode()), cpu=args.cpu, warmup=args.warmup,
                    samples=args.samples, platform=platform.platform(),
                    sources_sha256={str(p.relative_to(ROOT)): digest(p.read_bytes()) for p in sources + shared},
                    commands=[lean_cmd, native_cmd, katch_cmd],
                    protocol="Sequential Lean, native StacKAT, KATch. KATch guards both operands "
                    "with the three-value domain, as does native StacKAT. Checker timing excludes parsing and startup. "
                    "KATch clears caches before each parse; StacKAT retains AST interning and "
                    "computes witnesses. Native Scala and JavaScript implementations differ.")
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
