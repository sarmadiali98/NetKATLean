"""Record minimized Temporal disagreements against the native compiler."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile

from collect import ROOT, PIN
from cases import atom, both, neg, previous, test, write, seq, star, accepts
from run import native_input, native_accepts, parse_rules

HERE = Path(__file__).resolve().parent


def cases():
    src0, src1, pt1 = atom(0, 0), atom(0, 1), atom(1, 1)
    return [
        ("repeated-write", seq(write(0, 0), test(previous(src0)), write(0, 0)), (0, 0)),
        ("previous-after-star", seq(star(write(0, 0)), test(previous(src0)), write(0, 0)), (1, 1)),
        ("negated-port", test(neg(pt1)), (0, 1)),
        ("negated-source", test(neg(src0)), (0, 1)),
        ("negated-conjunction", test(neg(both(pt1, src1))), (1, 1)),
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--native", type=Path, required=True)
    parser.add_argument("--probe", type=Path, required=True)
    parser.add_argument("--native-source", type=Path, required=True)
    args = parser.parse_args()
    git = ["git", "-C", str(args.native_source.resolve())]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != PIN:
        parser.error("Unexpected native revision")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"], text=True).strip():
        parser.error("Modified native source")
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    prefix = ["taskset", "-c", "4"]
    lean = subprocess.check_output(prefix + ["lake", "env", "lean", "--run",
        str(HERE / "Edges.lean")], cwd=ROOT / "lean", text=True)
    (out / "lean.csv").write_text(lean)
    lean_results = dict(line.split(",") for line in lean.splitlines())
    records = []
    with tempfile.TemporaryDirectory(prefix="temporal-edges-") as directory:
        inp, rules = Path(directory) / "input.tkat", Path(directory) / "rules.txt"
        for name, policy, initial in cases():
            expected = accepts(policy, initial)
            if lean_results[name] != str(expected).lower():
                raise ValueError(f"Lean disagrees: {name}")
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
                    raise ValueError(f"Compiler failure: {name}")
                probe = subprocess.check_output(prefix + [str(args.probe.resolve()), str(inp),
                    str(167772161 + initial[0]), str(initial[1]), mode], text=True).strip()
                if probe not in ("true", "false"):
                    raise ValueError("Invalid probe")
                rule_text = rules.read_text()
                records.append(dict(case=name, mode=mode, initial=initial, input=inp.read_text(),
                    rules=rule_text, expected=expected, lean=lean_results[name] == "true",
                    native=native_accepts(parse_rules(rule_text), initial), automaton=probe == "true"))
    (out / "edges.json").write_text(json.dumps(records, indent=2) + "\n")
    def sha(path):
        return hashlib.sha256(path.read_bytes()).hexdigest()
    sources = [HERE / "edges.py", HERE / "Edges.lean", HERE / "collect.py",
               ROOT / "benchmarks/temporal-multifield/cases.py",
               ROOT / "benchmarks/temporal-multifield/run.py"]
    manifest = dict(native_revision=PIN, native_sha256=sha(args.native.resolve()),
                    probe_sha256=sha(args.probe.resolve()), cpu=4,
                    sources_sha256={str(p.relative_to(ROOT)): sha(p) for p in sources})
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"Recorded {len(records)} edge observations")


if __name__ == "__main__":
    main()
