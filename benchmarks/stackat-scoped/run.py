"""Compare well-bracketed scoped saves with the pinned StacKAT artifact."""
import argparse
import csv
import hashlib
import io
import json
from pathlib import Path
import platform
import statistics
import subprocess

from cases import cases, expected
from generate import native, source, DEST

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
ARTIFACT_SHA = "8b1b64e088b799d6bcca4191687e06c988c4c0afa295334c08b18bf873ee34be"
LEAN = ROOT / "lean/.lake/build/bin/stackat-scoped-bench"
NATIVE = ROOT / "benchmarks/stackat/native_timing.js"
SOURCES = [HERE / "cases.py", HERE / "generate.py", HERE / "run.py", DEST, NATIVE,
           ROOT / "packages/NetKATLean/NetKATLean/StacKAT/Scoped.lean"]


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def inputs() -> list[tuple[str, str, str]]:
    guard = "((f==0)+(f==1)+(f==2))"
    return [(name, f"{guard} ({native(a)})", f"{guard} ({native(b)})")
            for name, a, b in cases()]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--artifact", type=Path, required=True)
    parser.add_argument("--cpu", type=int, default=4)
    parser.add_argument("--warmup", type=int, default=8)
    parser.add_argument("--samples", type=int, default=7)
    parser.add_argument("--native-first", action="store_true")
    args = parser.parse_args()
    if args.warmup < 0 or args.samples < 1:
        parser.error("Invalid sample counts")
    if sha(args.artifact.read_bytes()) != ARTIFACT_SHA:
        parser.error("Unexpected native artifact hash")
    if DEST.read_text() != source():
        parser.error("Generated Lean source differs")
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    prefix = ["taskset", "-c", str(args.cpu)]
    request = dict(cases=inputs(), warmup=args.warmup, samples=args.samples)
    (out / "inputs.json").write_text(json.dumps(request, indent=2) + "\n")
    lean_cmd = prefix + [str(LEAN), str(args.warmup), str(args.samples)]
    native_cmd = prefix + ["node", str(NATIVE), str(args.artifact.resolve())]
    def lean():
        return list(csv.DictReader(io.StringIO(subprocess.check_output(lean_cmd, text=True))))
    def native_run():
        return json.loads(subprocess.check_output(native_cmd, input=json.dumps(request), text=True))
    if args.native_first:
        n, l = native_run(), lean()
    else:
        l, n = lean(), native_run()
    def index(rows):
        result = {(r["case"], int(r["sample"])): r for r in rows}
        keys = {(name, i) for name, _, _ in cases() for i in range(args.samples)}
        if set(result) != keys or len(rows) != len(keys):
            raise ValueError("Missing or duplicate observations")
        return result
    li, ni = index(l), index(n)
    rows = []
    for key in sorted(li):
        verdict = expected()[key[0]]
        if li[key]["verdict"] != str(verdict).lower() or ni[key]["verdict"] != verdict:
            raise ValueError(f"Verdict mismatch: {key}")
        rows.append(dict(case=key[0], sample=key[1], verdict=str(verdict).lower(),
                         lean_ns=int(li[key]["checker_ns"]), native_ns=ni[key]["checker_ns"],
                         native_parse_ns=ni[key]["parse_ns"]))
    with (out / "observations.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    with (out / "summary.csv").open("w", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["case", "verdict", "samples", "lean_median_ns", "native_median_ns"])
        for name, _, _ in cases():
            group = [r for r in rows if r["case"] == name]
            writer.writerow([name, group[0]["verdict"], len(group),
                             *(statistics.median(r[col] for r in group)
                               for col in ("lean_ns", "native_ns"))])
    manifest = dict(cpu=args.cpu, warmup=args.warmup, samples=args.samples,
                    native_first=args.native_first, native_sha256=ARTIFACT_SHA,
                    lean_sha256=sha(LEAN.read_bytes()), platform=platform.platform(),
                    sources_sha256={str(p.relative_to(ROOT)): sha(p.read_bytes()) for p in SOURCES},
                    protocol="Sequential engines, checker-only timing. Native also computes witnesses. "
                    "Finite field guards are rendered by the adapter. No timeout.")
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"{len(rows)} matched observations")


if __name__ == "__main__":
    main()
