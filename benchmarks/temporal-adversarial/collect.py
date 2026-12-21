"""Diagnostic differential fuzzing for the native Temporal adapter."""
import argparse
import hashlib
import json
from pathlib import Path
import random
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / "benchmarks/temporal-multifield"))
from cases import atom, previous, ever, both, neg, test, write, seq, choice, star, accepts
from run import native_input, native_accepts, parse_rules, PIN

SEED = 202612201
COUNT = 200


def corpus():
    rng = random.Random(SEED)
    atoms = [atom(f, v) for f in range(2) for v in range(2)]
    def formula(depth):
        if not depth or rng.randrange(3) == 0:
            return rng.choice(atoms)
        op = rng.randrange(4)
        if op == 0:
            return previous(formula(depth - 1))
        if op == 1:
            return ever(formula(depth - 1))
        if op == 2:
            return neg(formula(depth - 1))
        return both(formula(depth - 1), formula(depth - 1))
    def policy(depth):
        if not depth or rng.randrange(3) == 0:
            return write(rng.randrange(2), rng.randrange(2)) if rng.randrange(2) else test(formula(2))
        op = rng.randrange(3)
        if op == 0:
            return star(policy(depth - 1))
        if op == 1:
            return seq(policy(depth - 1), policy(depth - 1))
        return choice(policy(depth - 1), policy(depth - 1))
    return [(policy(3), (rng.randrange(2), rng.randrange(2))) for _ in range(COUNT)]


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--native-source", type=Path, required=True)
    parser.add_argument("--native", type=Path, required=True)
    parser.add_argument("--probe", type=Path, required=True)
    parser.add_argument("--cpu", type=int, default=4)
    args = parser.parse_args()
    git = ["git", "-C", str(args.native_source.resolve())]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != PIN:
        parser.error("Unexpected native revision")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"], text=True).strip():
        parser.error("Modified native source")
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    prefix = ["taskset", "-c", str(args.cpu)]
    records, disagreements = [], []
    with tempfile.TemporaryDirectory(prefix="temporal-adversarial-") as directory:
        inp, rules = Path(directory) / "input.tkat", Path(directory) / "rules.txt"
        for i, (policy, initial) in enumerate(corpus()):
            inp.write_text(native_input(policy))
            for mode in ("default", "no-opt"):
                if rules.exists():
                    rules.unlink()
                command = prefix + [str(args.native.resolve())]
                if mode == "no-opt":
                    command.append("-no-opt")
                proc = subprocess.run(command + ["-in", str(inp), "-out", str(rules)],
                                      capture_output=True, text=True, check=True)
                if "[Parse Error]" in proc.stdout or not rules.exists():
                    raise ValueError(f"Compiler failure on case {i}")
                probe = subprocess.check_output(prefix + [str(args.probe.resolve()), str(inp),
                    str(167772161 + initial[0]), str(initial[1]), mode], text=True).strip()
                if probe not in ("true", "false"):
                    raise ValueError(f"Invalid probe output: {probe}")
                expected = accepts(policy, initial)
                actual = native_accepts(parse_rules(rules.read_text()), initial)
                row = dict(case=i, mode=mode, policy=policy, initial=initial,
                           input=inp.read_text(), rules=rules.read_text(),
                           expected=expected, native=actual, automaton=probe == "true")
                records.append(row)
                if actual != expected or row["automaton"] != expected:
                    disagreements.append(dict(case=i, mode=mode, expected=expected,
                                              native=actual, automaton=row["automaton"]))
    (out / "observations.jsonl").write_text("".join(json.dumps(r, sort_keys=True) + "\n" for r in records))
    manifest = dict(seed=SEED, cases=COUNT, cpu=args.cpu, native_revision=PIN,
                    native_sha256=sha(args.native.resolve()), probe_sha256=sha(args.probe.resolve()),
                    sources_sha256={str(p.relative_to(ROOT)): sha(p) for p in
                        [HERE / "collect.py", HERE / "NativeMultiProbe.ml",
                         ROOT / "benchmarks/temporal-multifield/cases.py",
                         ROOT / "benchmarks/temporal-multifield/run.py"]},
                    disagreements=disagreements)
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"{len(records)} observations, {len(disagreements)} disagreements")
    if disagreements:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
