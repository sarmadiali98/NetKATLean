"""Compare restricted temporal source acceptance with native compiled rules."""
import argparse
import csv
import hashlib
import io
import json
from pathlib import Path
import platform
import subprocess
import tempfile
import time

from cases import accepts as source_accepts, cases, heldout_cases
from rules import accepts as native_accepts, parse_rules

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
PIN = "829d1847c18d77f40501fe4d988eec6e7867c94d"
LEAN = ROOT / "lean/.lake/build/bin/temporal-native-bench"


def formula(f: tuple) -> str:
    op, *args = f
    if op == "true":
        return "id"
    if op == "atom":
        return f"pt={args[0]}"
    if op == "neg":
        return f"-({formula(args[0])})"
    if op in ("previous", "ever"):
        name = "last" if op == "previous" else "ever"
        return f"{name}({formula(args[0])})"
    if op == "both":
        return f"({formula(args[0])} and {formula(args[1])})"
    raise ValueError(op)


def policy(p: tuple) -> str:
    op, *args = p
    if op == "id":
        return "id"
    if op == "write":
        # The upstream temporal monitor samples at dup. Write first so the
        # sampled packet is the new source head and the prior sample is old.
        return f"(pt<-{args[0]};dup)"
    if op == "guard":
        return f"({formula(args[0])})"
    if op in ("seq", "choice"):
        separator = ";" if op == "seq" else "+"
        return f"({policy(args[0])}{separator}{policy(args[1])})"
    if op == "star":
        return f"({policy(args[0])})*"
    raise ValueError(op)


def needs_history(p: tuple) -> bool:
    return p[0] in ("write", "previous", "ever") or any(
        needs_history(a) for a in p[1:] if isinstance(a, tuple)
    )


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--native-source", type=Path, required=True)
    parser.add_argument("--native", type=Path, required=True)
    parser.add_argument("--probe", type=Path, required=True,
                        help="Automaton probe built with build_probe.py")
    parser.add_argument("--cpu", type=int, default=4)
    parser.add_argument("--suite", choices=("initial", "held-out"), default="initial")
    parser.add_argument("--native-mode", choices=("default", "no-opt"), default="default")
    args = parser.parse_args()
    source = args.native_source.resolve()
    native = args.native.resolve()
    git = ["git", "-C", str(source)]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != PIN:
        parser.error(f"Native source must be at {PIN}")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"], text=True).strip():
        parser.error("Native tracked source is modified")
    subprocess.run(["python3", str(HERE / "generate.py"), "--check"] +
                   (["--held-out"] if args.suite == "held-out" else []), check=True)
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    prefix = ["taskset", "-c", str(args.cpu)]
    binary = LEAN.with_name("temporal-native-heldout-bench") if args.suite == "held-out" else LEAN
    lean_cmd = prefix + [str(binary)]
    start = time.perf_counter_ns()
    lean_csv = subprocess.check_output(lean_cmd, text=True)
    lean_wall = time.perf_counter_ns() - start
    (out / "lean.csv").write_text(lean_csv)
    lean = {row["case"]: row for row in csv.DictReader(io.StringIO(lean_csv))}
    rows = []
    native_records = []
    mismatches = []
    with tempfile.TemporaryDirectory(prefix="temporal-native-") as temporary:
        for name, p, initial in (heldout_cases() if args.suite == "held-out" else cases()):
            program = Path(temporary) / (name + ".tkat")
            rules = Path(temporary) / (name + ".rules")
            # The upstream local compiler drops guarded rules without a state tag.
            # Force the automaton path only for programs without temporal operations.
            suffix = ";pt<-accept" if needs_history(p) else ";dup;pt<-accept"
            program.write_text(f"({policy(p)}){suffix}\n")
            command = prefix + [str(native)] + (["-no-opt"] if args.native_mode == "no-opt" else [])
            command += ["-in", str(program), "-out", str(rules)]
            start = time.perf_counter_ns()
            proc = subprocess.run(command, capture_output=True, text=True, check=True)
            elapsed = time.perf_counter_ns() - start
            if "[Parse Error]" in proc.stdout or not rules.is_file():
                raise ValueError(f"Native compiler rejected {name}: {proc.stdout} {proc.stderr}")
            native_result = native_accepts(parse_rules(rules.read_text()), initial)
            probe = subprocess.run(prefix + [str(args.probe.resolve()), str(program),
                                   str(initial), args.native_mode], capture_output=True,
                                   text=True, check=True)
            if probe.stdout.strip() not in ("true", "false"):
                raise ValueError(f"Invalid automaton probe output: {name}: {probe.stdout}")
            native_records.append(dict(case=name, input=program.read_text(),
                                       rules=rules.read_text(), stdout=proc.stdout,
                                       stderr=proc.stderr, probe=probe.stdout))
            probe_result = probe.stdout.strip() == "true"
            oracle = source_accepts(p, initial)
            observed = lean[name]["accepted"]
            if observed != str(oracle).lower():
                raise ValueError(f"{name}: Lean={observed}, oracle={oracle}")
            if native_result != oracle or probe_result != oracle:
                mismatches.append(name)
            rows.append(dict(case=name, initial=initial, accepted=observed,
                             native_accepted=str(native_result).lower(),
                             automaton_accepted=str(probe_result).lower(),
                             lean_checker_ns=int(lean[name]["checker_ns"]), native_compile_ns=elapsed))
    (out / "native.jsonl").write_text("".join(json.dumps(r, sort_keys=True) + "\n" for r in native_records))
    if len(lean) != len(rows):
        raise ValueError("Unexpected Lean case count")
    with (out / "summary.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    sources = [*(HERE / name for name in ("cases.py", "run.py", "rules.py",
                "generate.py", "build_probe.py", "NativeAutomaton.ml")),
               ROOT / ("lean/DyNetKAT/BenchmarkTemporalNativeHeldOut.lean" if args.suite == "held-out"
                         else "lean/DyNetKAT/BenchmarkTemporalNative.lean")]
    manifest = dict(native_revision=PIN, native_sha256=digest(native),
                    probe_sha256=digest(args.probe.resolve()), lean_sha256=digest(binary), suite=args.suite,
                    cpu=args.cpu, native_mode=args.native_mode, mismatches=mismatches, platform=platform.platform(), lean_wall_ns=lean_wall,
                    sources_sha256={str(p.relative_to(ROOT)): digest(p) for p in sources},
                    protocol="One compilation and one Lean check per case, sequential on the same CPU. "
                    "Native time includes process startup and rule generation. Lean time is checker only. "
                    "These timings measure different tasks and are not speedups. "
                    "The restricted adapter simulates first-match port/state rules from initial state 1.")
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"{len(rows) - len(mismatches)}/{len(rows)} native, Lean and finite-oracle verdicts matched")
    if mismatches:
        raise SystemExit(f"Native disagreements: {', '.join(mismatches)}")


if __name__ == "__main__":
    main()
