"""Validate the saved Temporal review evidence without running native tools."""
from collections import Counter
import gzip
import hashlib
import json
from pathlib import Path

import campaign
from campaign import HERE, INGRESSES, inputs, native_accepts, parse_rules, sha


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ValueError(message)


def validate_pair(row: dict, expected: dict) -> None:
    require(row == expected, "Pair identity or verdict differs")


def verify_hash(path: Path, expected: str) -> None:
    require(sha(path) == expected, f"Evidence hash differs: {path.name}")


def validate_witness() -> None:
    from reproduce import first_matches
    folder = HERE / "results-cpu4"
    manifest = json.loads((folder / "manifest.json").read_text())
    require(manifest["cpu"] == 4 and manifest["input_sha256"] == sha(HERE / "input.tkat"),
            "Witness metadata")
    rows = json.loads((folder / "observations.json").read_text())
    require([(r["variant"], r["mode"]) for r in rows] ==
            [(v, m) for v in ("upstream", "two_changes", "coverage") for m in ("default", "no-opt")],
            "Witness cases")
    for row in rows:
        require(row["compiler_exit"] == row["probe_exit"] == row["stages_exit"] == 0,
                "Witness process failure")
        require(not row["source_accepts"] and not row["automaton_accepts"], "Witness source mismatch")
        verdict = native_accepts(parse_rules(row["rules"]), (0, 1))
        expected = row["variant"] != "coverage" and row["mode"] == "default"
        require(verdict == row["rules_accepts"] == expected, "Witness rule verdict")
        require(row["first_matches"] == first_matches(row["rules"]), "Witness first match")


def validate_lock() -> None:
    lock = json.loads((HERE / "evidence-lock.json").read_text())
    for name, digest in lock.items():
        verify_hash(HERE / name, digest)


def validate(root: Path) -> dict:
    manifest = json.loads((root / "manifest.json").read_text())
    require(manifest["cpu"] == 4 and manifest["seed"] == campaign.SEED, "Protocol")
    require(manifest["revision"] == campaign.collect.PIN, "Revision")
    require(manifest["script_sha256"] == sha(HERE / "campaign.py"), "Generator changed")
    for name in ("rules", "pairs"):
        require(sha(root / f"{name}.jsonl.gz") == manifest[f"{name}_sha256"], f"{name} hash")
    cases = inputs()
    unique = {rendered for rendered, _, _, _ in cases}
    require(len(unique) == manifest["unique_inputs"], "Unique inputs")
    require(manifest["deep_programs"] == 48 and manifest["deep_pairs"] == 192
            and manifest["holdout_draws"] == 1000, "Case counts")
    results = {}
    with gzip.open(root / "rules.jsonl.gz", "rt") as stream:
        for line in stream:
            row = json.loads(line)
            key = row["input"], row["variant"], row["mode"]
            require(key not in results and key[0] in unique and key[1] in ("baseline", "candidate")
                    and key[2] in ("default", "no-opt") and row["exit"] == 0, "Rule identity")
            actual = [native_accepts(parse_rules(row["rules"]), initial) for initial in INGRESSES]
            require(actual == row["verdicts"], "Rule verdict")
            results[key] = actual
    require(len(results) == 4 * len(unique), "Missing rule output")
    stats = {}
    with gzip.open(root / "pairs.jsonl.gz", "rt") as stream:
        for i, (rendered, policy, initial, deep) in enumerate(cases):
            expected = campaign.accepts(policy, initial)
            for mode in ("default", "no-opt"):
                for variant in ("baseline", "candidate"):
                    line = stream.readline()
                    require(bool(line), "Missing pair")
                    observed = results[rendered, variant, mode][INGRESSES.index(initial)]
                    group = "deep" if deep else "holdout"
                    target = dict(case=i, group=group, input_sha256=hashlib.sha256(rendered.encode()).hexdigest(),
                                  ingress=list(initial), mode=mode, variant=variant,
                                  expected=expected, observed=observed)
                    validate_pair(json.loads(line), target)
                    key = f"{group}/{variant}/{mode}"
                    count, misses = stats.get(key, (0, 0))
                    stats[key] = count + 1, misses + (observed != expected)
        require(not stream.readline(), "Extra pair")
    require({k: list(v) for k, v in stats.items()} == manifest["stats"], "Summary differs")
    return stats


def operators(term: tuple) -> Counter:
    counts = Counter([term[0]])
    for child in term[1:]:
        if isinstance(child, tuple):
            counts.update(operators(child))
    return counts


if __name__ == "__main__":
    validate_lock()
    validate_witness()
    stats = validate(HERE / "campaign-cpu4")
    print(json.dumps(stats, indent=2))
    counts = Counter()
    for policy in campaign.deep_cases():
        counts.update(operators(policy))
    print("Deep corpus operator occurrences:", dict(sorted(counts.items())))
