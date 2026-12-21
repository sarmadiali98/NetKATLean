"""Compare common-continuation DyNetKAT prefixes with KATch on finite schemas."""
import argparse
import csv
import hashlib
import io
import json
from pathlib import Path
import platform
import statistics
import subprocess

from cases import cases, postfix, relation, seq, test, union

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
PIN = "c47e7419c5b78f48361faeeaadfbe56b430eb224"
BINARY = ROOT / "lean/.lake/build/bin/dynet-prefix-bench"


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def guard(fields: int, values: int) -> tuple:
    return seq(*(union(*(test(f, v) for v in range(values))) for f in range(fields)))


def inputs() -> tuple[str, dict[str, bool]]:
    lines, expected = [], {}
    for name, fields, values, p, q in cases():
        domain = guard(fields, values)
        gp, gq = seq(domain, p), seq(domain, q)
        rp, rq = relation(p, fields, values), relation(q, fields, values)
        if relation(gp, fields, values) != rp or relation(gq, fields, values) != rq:
            raise ValueError(f"Guard changes finite semantics: {name}")
        expected[name] = rp == rq
        lines.append(f"{name}\t{fields}\t{values}\t{postfix(gp)}\t{postfix(gq)}\n")
    return "".join(lines), expected


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--katch-source", type=Path, required=True)
    parser.add_argument("--jar", type=Path, required=True)
    parser.add_argument("--cpu", type=int, default=4)
    parser.add_argument("--warmup", type=int, default=64)
    parser.add_argument("--samples", type=int, default=15)
    args = parser.parse_args()
    if args.warmup < 0 or args.samples < 1:
        parser.error("Invalid warmup or sample count")
    git = ["git", "-C", str(args.katch_source.resolve())]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != PIN:
        parser.error(f"KATch must be at {PIN}")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"], text=True).strip():
        parser.error("KATch tracked source is modified")
    data, expected = inputs()
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    path = out / "inputs.tsv"
    path.write_text(data)
    prefix = ["taskset", "-c", str(args.cpu)]
    commands = [
        prefix + [str(BINARY), str(path), str(args.warmup), str(args.samples)],
        prefix + ["java", "-Xms256m", "-Xmx4g", "-Xss10m", "-XX:ActiveProcessorCount=1",
                  "-cp", str(args.jar.resolve()), "nkpl.DyNetPrefixKatch", str(path),
                  str(args.warmup), str(args.samples)],
    ]
    indices = []
    keys = {(name, i) for name in expected for i in range(args.samples)}
    for command in commands:
        rows = list(csv.DictReader(io.StringIO(subprocess.check_output(command, text=True))))
        index = {(r["case"], int(r["sample"])): r for r in rows}
        if set(index) != keys or len(rows) != len(keys):
            raise ValueError("Missing or duplicate observations")
        for (name, _), row in index.items():
            if row["verdict"] != str(expected[name]).lower():
                raise ValueError(f"Verdict mismatch: {name}")
        indices.append(index)
    lean, katch = indices
    with (out / "observations.csv").open("w", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["case", "sample", "verdict", "lean_ns", "katch_ns", "katch_parse_ns"])
        for key in sorted(keys):
            writer.writerow([*key, lean[key]["verdict"], lean[key]["checker_ns"],
                             katch[key]["checker_ns"], katch[key]["parse_ns"]])
    with (out / "summary.csv").open("w", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["case", "verdict", "samples", "lean_median_ns", "katch_median_ns"])
        for name in expected:
            medians = [statistics.median(int(index[name, i]["checker_ns"]) for i in range(args.samples))
                       for index in indices]
            writer.writerow([name, str(expected[name]).lower(), args.samples, *medians])
    sources = [*HERE.glob("*.py"), HERE / "DyNetPrefixKatch.scala",
               ROOT / "lean/DyNetKAT/BenchmarkPacketPrefix.lean",
               ROOT / "packages/DyNetKATLean/DyNetKATLean/PacketPrefixCheck.lean"]
    manifest = dict(cpu=args.cpu, warmup=args.warmup, samples=args.samples, platform=platform.platform(),
                    katch_revision=PIN, jar_sha256=digest(args.jar), lean_sha256=digest(BINARY),
                    inputs_sha256=digest(path), commands=commands,
                    sources_sha256={str(p.relative_to(ROOT)): digest(p) for p in sources},
                    protocol="Sequential engines, same CPU, persistent warmed KATch JVM. "
                    "Guarded finite-schema prefixes only. No timeout. Parsing excluded. "
                    "KATch caches cleared before each parse.")
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
