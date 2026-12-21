"""Test two candidate native fixes in a disposable checkout.

This experiment never modifies the supplied upstream checkout. Results are
empirical comparisons against the finite source oracle, not Lean proofs.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile

from collect import HERE, PIN
from run import native_accepts, parse_rules


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def replace_once(path: Path, old: str, new: str) -> None:
    text = path.read_text()
    if text.count(old) != 1:
        raise ValueError(f"Unexpected upstream source: {path}")
    path.write_text(text.replace(old, new))


def build(source: Path, log: Path) -> Path:
    with log.open("w") as stream:
        subprocess.run(["ocamlbuild", "-use-ocamlfind", "-r", "src/tkat.native"],
                       cwd=source, stdout=stream, stderr=subprocess.STDOUT, check=True)
    return source / "_build/src/tkat.native"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Clean pinned native checkout")
    parser.add_argument("output", type=Path, help="New evidence directory")
    parser.add_argument("--cpu", type=int, default=4)
    args = parser.parse_args()
    source = args.source.resolve()
    git = ["git", "-C", str(source)]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != PIN:
        parser.error("Unexpected native revision")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"], text=True).strip():
        parser.error("Modified native source")
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    ledger = HERE / "results-cpu4/observations.jsonl"
    rows = [json.loads(line) for line in ledger.read_text().splitlines()]
    metadata = {"revision": PIN, "cpu": args.cpu, "ledger_sha256": sha(ledger),
                "experiment_sha256": sha(Path(__file__)), "variants": {}}
    with tempfile.TemporaryDirectory(prefix="temporal-native-experiment-") as tmp:
        checkout = Path(tmp) / "source"
        subprocess.run(["git", "clone", "--quiet", "--no-hardlinks", str(source), str(checkout)], check=True)
        subprocess.run(["git", "-C", str(checkout), "checkout", "--quiet", "--detach", PIN], check=True)
        replace_once(checkout / "src/automata.ml",
                     "if TInt.exists (fun (i,_) -> i = 0) us then",
                     "if final_loop && TInt.exists (fun (i,_) -> i = 0) us then")
        for variant in ("pruning-only", "pruning-and-rules"):
            if variant == "pruning-and-rules":
                replace_once(checkout / "src/fdd.ml",
                             "fall_through_elim (remove_without_state rules)",
                             "fall_through_elim rules")
            binary = build(checkout, Path(tmp) / f"{variant}.log")
            # Hash the source changes as well as the built executable.
            diff = subprocess.check_output(["git", "-C", str(checkout), "diff", "--unified=0", "--", "src"], text=True)
            (out / f"{variant}.patch").write_text(diff)
            observations = []
            with tempfile.TemporaryDirectory(prefix="temporal-rules-") as work:
                inp, rules = Path(work) / "input.tkat", Path(work) / "rules.txt"
                for row in rows:
                    inp.write_text(row["input"])
                    if rules.exists():
                        rules.unlink()
                    command = ["taskset", "-c", str(args.cpu), str(binary)]
                    if row["mode"] == "no-opt":
                        command.append("-no-opt")
                    process = subprocess.run(command + ["-in", str(inp), "-out", str(rules)],
                                             capture_output=True, text=True, check=True)
                    if "[Parse Error]" in process.stdout or not rules.exists():
                        raise ValueError(f"Compiler failure: {row['case']}")
                    rule_text = rules.read_text()
                    verdict = native_accepts(parse_rules(rule_text), tuple(row["initial"]))
                    observations.append(dict(case=row["case"], mode=row["mode"], expected=row["expected"],
                                             original=row["native"], experimental=verdict, rules=rule_text))
            path = out / f"{variant}.jsonl"
            path.write_text("".join(json.dumps(row, sort_keys=True) + "\n" for row in observations))
            metadata["variants"][variant] = {
                "binary_sha256": sha(binary), "patch_sha256": sha(out / f"{variant}.patch"),
                "observations_sha256": sha(path), "observations": len(observations),
                "mismatches": sum(r["experimental"] != r["expected"] for r in observations),
                "changed": sum(r["experimental"] != r["original"] for r in observations)}
    (out / "manifest.json").write_text(json.dumps(metadata, indent=2) + "\n")
    print(json.dumps(metadata["variants"], indent=2))


if __name__ == "__main__":
    main()
