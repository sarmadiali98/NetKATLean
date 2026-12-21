"""Run the two-field Temporal NetKAT differential campaign."""
import argparse
import csv
import hashlib
import io
import json
from pathlib import Path
import platform
import re
import subprocess
import tempfile
import time

from cases import accepts, cases
from generate import DEST, source

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
PIN = "829d1847c18d77f40501fe4d988eec6e7867c94d"
LEAN = ROOT / "lean/.lake/build/bin/temporal-multifield-bench"
FIELDS = ("src", "pt")
VALUES = (("167772161/32", "167772162/32"), ("0", "1"))
INPUT_VALUES = (("10.0.0.1/32", "10.0.0.2/32"), ("0", "1"))


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def formula(f: tuple) -> str:
    op, *args = f
    if op == "atom":
        field, value = args
        return f"{FIELDS[field]}={INPUT_VALUES[field][value]}"
    if op == "neg":
        return f"-({formula(args[0])})"
    if op == "both":
        return f"({formula(args[0])} and {formula(args[1])})"
    if op in ("previous", "ever"):
        return f"{'last' if op == 'previous' else 'ever'}({formula(args[0])})"
    raise ValueError(f)


def policy(p: tuple) -> str:
    op, *args = p
    if op == "write":
        field, value = args
        return f"({FIELDS[field]}<-{INPUT_VALUES[field][value]};dup)"
    if op == "test":
        return f"({formula(args[0])})"
    if op == "star":
        return f"({policy(args[0])})*"
    sep = {"seq": ";", "choice": "+"}[op]
    return f"({policy(args[0])}{sep}{policy(args[1])})"


def history(p: tuple) -> bool:
    return p[0] in ("write", "previous", "ever") or any(
        history(c) for c in p[1:] if isinstance(c, tuple))


def assignments(text: str, separator: str) -> dict[str, str]:
    result = {}
    for item in text.split(",") if text else []:
        parts = item.split(separator)
        if len(parts) != 2:
            raise ValueError(item)
        field, value = parts
        if field in result or field not in (*FIELDS, "state") or not re.fullmatch(r"[A-Za-z0-9_/]+", value):
            raise ValueError(item)
        if field == "state" and not value.isdecimal():
            raise ValueError(item)
        if field == "src" and not re.fullmatch(r"[0-9]+/32", value):
            raise ValueError(f"Only exact IPv4 addresses are supported: {item}")
        result[field] = value
    return result


def parse_rules(text: str) -> list[tuple[dict, list[dict]]]:
    lines = text.splitlines()
    if len(lines) < 3 or not re.fullmatch(r"=+", lines[0]) or lines[-1] != lines[0]:
        raise ValueError("Missing rule delimiters")
    rules = []
    for line in lines[1:-1]:
        m = re.fullmatch(r"\[(.*?)\]\s+==>\s+(\S.*)", line)
        if not m:
            raise ValueError(line)
        predicate, actions = m.groups()
        if actions == "drop":
            updates = []
        elif actions == "id":
            updates = [{}]
        elif re.fullmatch(r"\{\{[^{}]*\}(?:,\{[^{}]*\})*\}", actions):
            updates = [assignments(a, "<-") for a in re.findall(r"\{([^{}]*)\}", actions)]
        else:
            raise ValueError(actions)
        rules.append((assignments(predicate, "="), updates))
    return rules


def native_accepts(rules: list[tuple[dict, list[dict]]], initial: tuple[int, int]) -> bool:
    start = (VALUES[0][initial[0]], VALUES[1][initial[1]], "1")
    todo, seen = [start], {start}
    while todo:
        src, pt, state = todo.pop()
        if pt == "accept":
            return True
        packet = dict(src=src, pt=pt, state=state)
        for predicate, actions in rules:
            if all(packet[k] == v for k, v in predicate.items()):
                for action in actions:
                    out = packet | action
                    nxt = out["src"], out["pt"], out["state"]
                    if nxt not in seen:
                        seen.add(nxt)
                        todo.append(nxt)
                break
    return False


def native_input(p: tuple) -> str:
    suffix = ";pt<-accept" if history(p) else ";dup;pt<-accept"
    return f"({policy(p)}){suffix}\n"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--native-source", type=Path, required=True)
    parser.add_argument("--native", type=Path, required=True)
    parser.add_argument("--cpu", type=int, default=4)
    parser.add_argument("--native-mode", choices=("default", "no-opt"), default="default")
    args = parser.parse_args()
    git = ["git", "-C", str(args.native_source.resolve())]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != PIN:
        parser.error("Unexpected native revision")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"], text=True).strip():
        parser.error("Modified native source")
    if DEST.read_text() != source():
        parser.error("Generated Lean source differs")
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    prefix = ["taskset", "-c", str(args.cpu)]
    lean_text = subprocess.check_output(prefix + [str(LEAN)], text=True)
    (out / "lean.csv").write_text(lean_text)
    lean = list(csv.DictReader(io.StringIO(lean_text)))
    if [r["case"] for r in lean] != [name for name, _, _ in cases()]:
        raise ValueError("Lean case mismatch")
    records, summary = [], []
    with tempfile.TemporaryDirectory(prefix="temporal-multi-") as tmp:
        inp, rules = Path(tmp) / "input.tkat", Path(tmp) / "rules.txt"
        for (name, p, initial), row in zip(cases(), lean):
            inp.write_text(native_input(p))
            command = prefix + [str(args.native.resolve())]
            if args.native_mode == "no-opt":
                command.append("-no-opt")
            command += ["-in", str(inp), "-out", str(rules)]
            start = time.perf_counter_ns()
            proc = subprocess.run(command, capture_output=True, text=True, check=True)
            elapsed = time.perf_counter_ns() - start
            if "[Parse Error]" in proc.stdout or not rules.exists():
                raise ValueError(f"Native compiler rejected {name}")
            rule_text = rules.read_text()
            observed = native_accepts(parse_rules(rule_text), initial)
            expected = accepts(p, initial)
            records.append(dict(case=name, input=inp.read_text(), rules=rule_text,
                                stdout=proc.stdout, stderr=proc.stderr))
            summary.append(dict(case=name, accepted=str(expected).lower(),
                                lean=row["accepted"], native=str(observed).lower(),
                                lean_checker_ns=int(row["checker_ns"]), native_compile_ns=elapsed))
            rules.unlink()
    (out / "native.jsonl").write_text("".join(json.dumps(r, sort_keys=True) + "\n" for r in records))
    with (out / "summary.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=summary[0].keys())
        writer.writeheader()
        writer.writerows(summary)
    mismatches = [r["case"] for r in summary if r["accepted"] != r["lean"] or r["accepted"] != r["native"]]
    files = [HERE / n for n in ("cases.py", "generate.py", "run.py")] + [DEST]
    manifest = dict(native_revision=PIN, native_sha256=digest(args.native.resolve()),
                    lean_sha256=digest(LEAN), cpu=args.cpu, native_mode=args.native_mode,
                    platform=platform.platform(), mismatches=mismatches,
                    sources_sha256={str(p.relative_to(ROOT)): digest(p) for p in files},
                    protocol="Single Lean check and native compilation per case. Native includes startup; "
                    "Lean checker time excludes startup. Different tasks, no speedup claim.")
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"{len(summary) - len(mismatches)}/{len(summary)} matched")
    if mismatches:
        raise SystemExit(f"Disagreements: {mismatches}")


if __name__ == "__main__":
    main()
