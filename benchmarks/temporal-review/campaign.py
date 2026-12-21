"""Replay the saved Temporal holdout and a disjoint deeper corpus."""
import argparse
import gzip
import hashlib
import json
from pathlib import Path
import random
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "benchmarks/temporal-adversarial"))
import collect  # noqa: E402
from run import native_accepts, native_input, parse_rules  # noqa: E402
from cases import atom, both, neg, previous, ever, test, write, seq, choice, star, accepts  # noqa: E402

INGRESSES = [(a, b) for a in range(2) for b in range(2)]
SEED = 2026122103


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def deep_cases() -> list[tuple]:
    excluded = set()
    for folder in ("results-cpu4", "holdout-cpu4"):
        ledger = collect.HERE / folder / "observations.jsonl"
        excluded.update(json.loads(line)["input"] for line in ledger.read_text().splitlines())
    excluded.add((HERE / "input.tkat").read_text())
    rng = random.Random(SEED)
    atoms = [atom(f, v) for f in range(2) for v in range(2)]

    def formula(depth: int) -> tuple:
        if depth == 0:
            return rng.choice(atoms)
        op = rng.randrange(4)
        if op == 0:
            return previous(formula(depth - 1))
        if op == 1:
            return ever(formula(depth - 1))
        if op == 2:
            return neg(formula(depth - 1))
        return both(formula(depth - 1), formula(depth - 1))

    result = []
    while len(result) < 48:
        a, b = rng.sample(range(2), 2)
        p = seq(write(a, rng.randrange(2)), write(a, rng.randrange(2)),
                test(formula(3 + rng.randrange(2))))
        if len(result) % 3 == 0:
            p = choice(p, seq(write(b, rng.randrange(2)), test(formula(3))))
        elif len(result) % 3 == 1:
            p = seq(star(choice(write(a, rng.randrange(2)), write(b, rng.randrange(2)))),
                    p)
        rendered = native_input(p)
        if rendered not in excluded:
            excluded.add(rendered)
            result.append(p)
    return result


def inputs() -> list[tuple[str, tuple, tuple[int, int], bool]]:
    collect.SEED, collect.COUNT = 2026122101, 1000
    old = [(native_input(p), p, initial, False) for p, initial in collect.corpus()]
    new = [(native_input(p), p, initial, True) for p in deep_cases() for initial in INGRESSES]
    return old + new


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--baseline", type=Path, required=True)
    parser.add_argument("--candidate", type=Path, required=True)
    args = parser.parse_args()
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    cases = inputs()
    old_rows = [json.loads(line) for line in
                (collect.HERE / "holdout-cpu4/observations.jsonl").read_text().splitlines()]
    for i, (rendered, _, initial, _) in enumerate(cases[:1000]):
        for j in range(2):
            old = old_rows[2 * i + j]
            if old["input"] != rendered or old["initial"] != list(initial):
                raise ValueError("Saved holdout differs from generator")
    expected = [(rendered, initial, accepts(p, initial), deep)
                for rendered, p, initial, deep in cases]
    unique = {rendered for rendered, _, _, _ in expected}
    stats = {}
    prefix = ["taskset", "-c", "4"]
    with tempfile.TemporaryDirectory(prefix="temporal-campaign-") as tmp:
        inp, rules = Path(tmp) / "input.tkat", Path(tmp) / "rules.txt"
        with gzip.open(out / "rules.jsonl.gz", "wt") as ledger:
            for rendered in sorted(unique):
                inp.write_text(rendered)
                for name, binary in (("baseline", args.baseline), ("candidate", args.candidate)):
                    for mode in ("default", "no-opt"):
                        if rules.exists():
                            rules.unlink()
                        command = prefix + [str(binary.resolve())]
                        if mode == "no-opt":
                            command.append("-no-opt")
                        proc = subprocess.run(command + ["-in", str(inp), "-out", str(rules)],
                                              capture_output=True, text=True, check=True)
                        if "[Parse Error]" in proc.stdout or not rules.exists():
                            raise ValueError("Native compiler failed")
                        raw = rules.read_text()
                        parsed = parse_rules(raw)
                        verdicts = [native_accepts(parsed, initial) for initial in INGRESSES]
                        ledger.write(json.dumps(dict(input=rendered, variant=name, mode=mode,
                            rules=raw, verdicts=verdicts, exit=proc.returncode,
                            stdout=proc.stdout, stderr=proc.stderr), sort_keys=True) + "\n")
    observed = {}
    with gzip.open(out / "rules.jsonl.gz", "rt") as ledger:
        for line in ledger:
            row = json.loads(line)
            observed[row["input"], row["variant"], row["mode"]] = row["verdicts"]
    with gzip.open(out / "pairs.jsonl.gz", "wt") as ledger:
        for i, (rendered, initial, expected_value, deep) in enumerate(expected):
            for mode in ("default", "no-opt"):
                for name in ("baseline", "candidate"):
                    value = observed[rendered, name, mode][INGRESSES.index(initial)]
                    group = "deep" if deep else "holdout"
                    key = f"{group}/{name}/{mode}"
                    count, misses = stats.get(key, (0, 0))
                    stats[key] = count + 1, misses + (value != expected_value)
                    ledger.write(json.dumps(dict(case=i, group=group, input_sha256=hashlib.sha256(
                        rendered.encode()).hexdigest(), ingress=initial, mode=mode,
                        variant=name, expected=expected_value, observed=value), sort_keys=True) + "\n")
    manifest = dict(cpu=4, seed=SEED, deep_programs=48, deep_pairs=192,
        unique_inputs=len(unique), holdout_draws=1000, revision=collect.PIN,
        baseline_sha256=sha(args.baseline), candidate_sha256=sha(args.candidate),
        script_sha256=sha(Path(__file__)), rules_sha256=sha(out / "rules.jsonl.gz"),
        pairs_sha256=sha(out / "pairs.jsonl.gz"), stats=stats)
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(json.dumps(manifest, indent=2))


if __name__ == "__main__":
    main()
