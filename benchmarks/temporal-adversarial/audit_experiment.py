"""Audit the saved experimental native patches and verdicts offline."""
import json
from pathlib import Path

import collect
from experiment import sha
from run import native_accepts, native_input, parse_rules


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ValueError(message)


def main() -> None:
    root = Path(__file__).resolve().parent
    folder = root / "experimental-cpu4"
    manifest = json.loads((folder / "manifest.json").read_text())
    ledger = root / "results-cpu4/observations.jsonl"
    require(manifest["revision"] == collect.PIN and manifest["cpu"] == 4, "Wrong experiment metadata")
    require(manifest["ledger_sha256"] == sha(ledger), "Original ledger changed")
    require(manifest["experiment_sha256"] == sha(root / "experiment.py"), "Experiment source changed")
    require(set(manifest["variants"]) == {"pruning-only", "pruning-and-rules"}, "Missing variant")
    original = [json.loads(line) for line in ledger.read_text().splitlines()]
    for variant, info in manifest["variants"].items():
        path = folder / f"{variant}.jsonl"
        require(sha(path) == info["observations_sha256"], f"{variant}: ledger hash")
        require(sha(folder / f"{variant}.patch") == info["patch_sha256"], f"{variant}: patch hash")
        rows = [json.loads(line) for line in path.read_text().splitlines()]
        require(len(rows) == len(original) == info["observations"], f"{variant}: count")
        for row, base in zip(rows, original):
            require((row["case"], row["mode"], row["expected"], row["original"]) ==
                    (base["case"], base["mode"], base["expected"], base["native"]), f"{variant}: identity")
            require(row["experimental"] == native_accepts(parse_rules(row["rules"]), tuple(base["initial"])),
                    f"{variant}: rule verdict")
        require(sum(r["experimental"] != r["expected"] for r in rows) == info["mismatches"], f"{variant}: mismatches")
        require(sum(r["experimental"] != r["original"] for r in rows) == info["changed"], f"{variant}: changes")
    folder = root / "holdout-cpu4"
    manifest = json.loads((folder / "manifest.json").read_text())
    require((manifest["seed"], manifest["cases"], manifest["cpu"], manifest["revision"]) ==
            (2026122101, 1000, 4, collect.PIN), "Wrong holdout metadata")
    require(manifest["script_sha256"] == sha(root / "holdout.py"), "Holdout source changed")
    require(manifest["generator_sha256"] == sha(root / "collect.py"), "Generator changed")
    require(manifest["patch_sha256"] == sha(root / "experimental-cpu4/pruning-and-rules.patch"), "Patch changed")
    path = folder / "observations.jsonl"
    require(manifest["observations_sha256"] == sha(path), "Holdout ledger changed")
    collect.SEED, collect.COUNT = manifest["seed"], manifest["cases"]
    cases = collect.corpus()
    rows = [json.loads(line) for line in path.read_text().splitlines()]
    require(len(rows) == 2 * len(cases) == manifest["observations"], "Holdout count")
    for i, (policy, initial) in enumerate(cases):
        for j, mode in enumerate(("default", "no-opt")):
            row = rows[2 * i + j]
            require((row["case"], row["mode"], row["initial"]) == (i, mode, list(initial)), "Holdout identity")
            require(row["policy"] == json.loads(json.dumps(policy)), "Holdout policy")
            require(row["input"] == native_input(policy) and row["expected"] == collect.accepts(policy, initial),
                    "Holdout source verdict")
            require(row["experimental"] == native_accepts(parse_rules(row["rules"]), initial), "Holdout rule verdict")
    require(sum(r["experimental"] != r["expected"] for r in rows) == manifest["mismatches"], "Holdout mismatches")
    print("Experimental native evidence audited: 800 paired and 2,000 held-out observations")


if __name__ == "__main__":
    main()
