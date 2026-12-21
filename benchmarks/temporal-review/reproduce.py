"""Capture the Temporal witness at each native stage without modifying upstream."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "temporal-multifield"))
from run import native_accepts, parse_rules  # noqa: E402


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def first_matches(rules: str) -> list[dict]:
    parsed = parse_rules(rules)
    packets = [
        {"src": "167772161/32", "pt": "1", "state": "1"},
        {"src": "167772161/32", "pt": "0", "state": "2"},
    ]
    result = []
    for packet in packets:
        for index, (predicate, actions) in enumerate(parsed):
            if all(packet[key] == value for key, value in predicate.items()):
                result.append(dict(packet=packet, index=index, predicate=predicate, actions=actions))
                break
        else:
            raise ValueError("No matching rule")
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="New directory")
    parser.add_argument("--variant", nargs=4, action="append", required=True,
                        metavar=("NAME", "COMPILER", "AUTOMATON_PROBE", "RULES_PROBE"))
    args = parser.parse_args()
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    records, tools = [], {}
    inp = HERE / "input.tkat"
    prefix = ["taskset", "-c", "4"]
    with tempfile.TemporaryDirectory(prefix="temporal-review-") as tmp:
        rules = Path(tmp) / "rules.txt"
        for name, compiler, automaton, stages in args.variant:
            if not name.isidentifier() or name in tools:
                raise ValueError("Invalid or duplicate variant")
            paths = [Path(p).resolve() for p in (compiler, automaton, stages)]
            tools[name] = dict(zip(("compiler", "automaton_probe", "rules_probe"), map(sha, paths)))
            stage_output = subprocess.run(prefix + [str(paths[2]), str(inp)], capture_output=True,
                                          text=True, check=True)
            (out / f"{name}-stages.txt").write_text(stage_output.stdout)
            for mode in ("default", "no-opt"):
                if rules.exists():
                    rules.unlink()
                command = prefix + [str(paths[0])]
                if mode == "no-opt":
                    command.append("-no-opt")
                process = subprocess.run(command + ["-in", str(inp), "-out", str(rules)],
                                         capture_output=True, text=True, check=True)
                if "[Parse Error]" in process.stdout or not rules.exists():
                    raise ValueError("Native compiler failed")
                raw = rules.read_text()
                probe = subprocess.run(prefix + [str(paths[1]), str(inp), "167772161", "1", mode],
                                       capture_output=True, text=True, check=True)
                if probe.stdout.strip() not in ("true", "false"):
                    raise ValueError("Invalid automaton output")
                records.append(dict(variant=name, mode=mode, ingress=[0, 1], source_accepts=False,
                                    automaton_accepts=probe.stdout.strip() == "true",
                                    rules_accepts=native_accepts(parse_rules(raw), (0, 1)),
                                    rules=raw, first_matches=first_matches(raw),
                                    compiler_exit=process.returncode, compiler_stdout=process.stdout,
                                    compiler_stderr=process.stderr, probe_exit=probe.returncode,
                                    probe_stderr=probe.stderr, stages_exit=stage_output.returncode,
                                    stages_stderr=stage_output.stderr))
    (out / "observations.json").write_text(json.dumps(records, indent=2) + "\n")
    (out / "manifest.json").write_text(json.dumps(dict(cpu=4, revision="829d1847c18d77f40501fe4d988eec6e7867c94d",
        input_sha256=sha(inp), runner_sha256=sha(Path(__file__)), tools=tools), indent=2) + "\n")
    print(json.dumps([{k: r[k] for k in ("variant", "mode", "automaton_accepts", "rules_accepts")}
                      for r in records], indent=2))


if __name__ == "__main__":
    main()
