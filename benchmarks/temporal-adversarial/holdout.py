"""Validate the experimental native patch on a fresh seeded corpus."""
import argparse
import json
from pathlib import Path
import subprocess
import tempfile

import collect
from experiment import build, sha
from run import native_accepts, native_input, parse_rules


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--cpu", type=int, default=4)
    args = parser.parse_args()
    source = args.source.resolve()
    git = ["git", "-C", str(source)]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != collect.PIN:
        parser.error("Unexpected native revision")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"], text=True).strip():
        parser.error("Modified native source")
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    patch = collect.HERE / "experimental-cpu4/pruning-and-rules.patch"
    manifest = json.loads((patch.parent / "manifest.json").read_text())
    import hashlib
    if hashlib.sha256(patch.read_bytes()).hexdigest() != manifest["variants"]["pruning-and-rules"]["patch_sha256"]:
        raise ValueError("Experimental patch hash differs")
    collect.SEED, collect.COUNT = 2026122101, 1000
    cases = collect.corpus()
    records = []
    with tempfile.TemporaryDirectory(prefix="temporal-holdout-") as tmp:
        checkout = Path(tmp) / "source"
        subprocess.run(["git", "clone", "--quiet", "--no-hardlinks", str(source), str(checkout)], check=True)
        subprocess.run(["git", "-C", str(checkout), "checkout", "--quiet", "--detach", collect.PIN], check=True)
        subprocess.run(["git", "-C", str(checkout), "apply", "--unidiff-zero", str(patch)], check=True)
        binary = build(checkout, Path(tmp) / "build.log")
        binary_hash = sha(binary)
        inp, rules = Path(tmp) / "input.tkat", Path(tmp) / "rules.txt"
        for i, (policy, initial) in enumerate(cases):
            inp.write_text(native_input(policy))
            for mode in ("default", "no-opt"):
                if rules.exists():
                    rules.unlink()
                command = ["taskset", "-c", str(args.cpu), str(binary)]
                if mode == "no-opt":
                    command.append("-no-opt")
                proc = subprocess.run(command + ["-in", str(inp), "-out", str(rules)],
                                      capture_output=True, text=True, check=True)
                if "[Parse Error]" in proc.stdout or not rules.exists():
                    raise ValueError(f"Compiler failure: {i}")
                text = rules.read_text()
                records.append(dict(case=i, mode=mode, policy=policy, initial=initial,
                                    input=inp.read_text(), rules=text,
                                    expected=collect.accepts(policy, initial),
                                    experimental=native_accepts(parse_rules(text), initial)))
    ledger = out / "observations.jsonl"
    ledger.write_text("".join(json.dumps(row, sort_keys=True) + "\n" for row in records))
    mismatches = sum(r["expected"] != r["experimental"] for r in records)
    metadata = dict(seed=collect.SEED, cases=collect.COUNT, cpu=args.cpu, revision=collect.PIN,
                    patch_sha256=sha(patch), binary_sha256=binary_hash,
                    script_sha256=sha(Path(__file__)), generator_sha256=sha(collect.HERE / "collect.py"),
                    observations_sha256=sha(ledger), observations=len(records), mismatches=mismatches)
    (out / "manifest.json").write_text(json.dumps(metadata, indent=2) + "\n")
    print(f"{len(records)} observations, {mismatches} mismatches")
    if mismatches:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
