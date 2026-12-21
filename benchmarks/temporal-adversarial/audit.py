"""Check the saved diagnostic ledger, including its disagreements."""
import hashlib
import json
from pathlib import Path

from collect import ROOT, HERE, SEED, COUNT, corpus
from run import native_input, native_accepts, parse_rules
from cases import accepts
from edges import cases as edge_cases


def main():
    directory = HERE / "results-cpu4"
    manifest = json.loads((directory / "manifest.json").read_text())
    for name, digest in manifest["sources_sha256"].items():
        if hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != digest:
            raise ValueError(f"Source hash mismatch: {name}")
    if manifest["seed"] != SEED or manifest["cases"] != COUNT:
        raise ValueError("Corpus metadata differs")
    rows = [json.loads(line) for line in (directory / "observations.jsonl").read_text().splitlines()]
    if len(rows) != 2 * COUNT:
        raise ValueError("Observation count differs")
    disagreements = []
    for i, (policy, initial) in enumerate(corpus()):
        for j, mode in enumerate(("default", "no-opt")):
            row = rows[2 * i + j]
            if (row["case"], row["mode"], row["initial"]) != (i, mode, list(initial)):
                raise ValueError(f"Observation identity differs: {i} {mode}")
            if row["policy"] != json.loads(json.dumps(policy)):
                raise ValueError(f"Policy differs: {i} {mode}")
            if row["input"] != native_input(policy) or row["expected"] != accepts(policy, initial):
                raise ValueError(f"Source verdict differs: {i} {mode}")
            if row["native"] != native_accepts(parse_rules(row["rules"]), initial):
                raise ValueError(f"Rule verdict differs: {i} {mode}")
            if row["native"] != row["expected"] or row["automaton"] != row["expected"]:
                disagreements.append({k: row[k] for k in
                                      ("case", "mode", "expected", "native", "automaton")})
    if disagreements != manifest["disagreements"]:
        raise ValueError("Disagreement ledger differs")
    edge_manifest = json.loads((HERE / "edge-results/manifest.json").read_text())
    for name, digest in edge_manifest["sources_sha256"].items():
        if hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != digest:
            raise ValueError(f"Edge source hash mismatch: {name}")
    edges = json.loads((HERE / "edge-results/edges.json").read_text())
    lean = dict(line.split(",") for line in (HERE / "edge-results/lean.csv").read_text().splitlines())
    if len(edges) != 2 * len(edge_cases()):
        raise ValueError("Edge count differs")
    for i, (name, policy, initial) in enumerate(edge_cases()):
        for j, mode in enumerate(("default", "no-opt")):
            row = edges[2 * i + j]
            expected = accepts(policy, initial)
            if (row["case"], row["mode"], row["initial"]) != (name, mode, list(initial)):
                raise ValueError(f"Edge identity differs: {name}")
            if row["input"] != native_input(policy) or row["expected"] != expected:
                raise ValueError(f"Edge input differs: {name}")
            if row["lean"] != expected or lean[name] != str(expected).lower():
                raise ValueError(f"Lean edge differs: {name}")
            if row["native"] != native_accepts(parse_rules(row["rules"]), initial):
                raise ValueError(f"Edge rule verdict differs: {name}")
    stage_manifest = json.loads((HERE / "edge-results/rule-stages-manifest.json").read_text())
    for name, digest in stage_manifest["files_sha256"].items():
        if hashlib.sha256((HERE / name).read_bytes()).hexdigest() != digest:
            raise ValueError(f"Rule-stage hash mismatch: {name}")
    stages = (HERE / "edge-results/negated-port-rule-stages.txt").read_text()
    for name, expected in (("raw", False), ("optimized-1", True), ("optimized-2", True)):
        section = stages.split(name + "\n", 1)[1].split("optimized-", 1)[0]
        rules = "\n".join(line for line in section.splitlines() if not line.startswith("rule:"))
        if native_accepts(parse_rules(rules), (0, 1)) != expected:
            raise ValueError(f"Unexpected rule-stage verdict: {name}")
    print(f"{len(rows)} observations audited, {len(disagreements)} disagreements retained")


if __name__ == "__main__":
    main()
