"""Audit saved E2 verdicts and file integrity without running native tools."""
import argparse
import hashlib
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "scripts"))
from v11_campaign import FIXED, native_records, queries, reference_records


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def require(condition, message):
    if not condition:
        raise ValueError(message)


def audit(root):
    lock = json.loads((HERE / "lock.json").read_text())
    manifest = json.loads((root / "manifest.json").read_text())
    results = json.loads((root / "results.json").read_text())
    names = [*FIXED, *(f"fattree_6_pods_{g}.json" for g in
                      ("reachability_1", "reachability_2", "waypointing", "all_properties"))]
    require(set(names) == set(lock["inputs"]), "input lock membership")
    require({p.name for p in root.iterdir() if p.is_dir()} ==
            {n.removesuffix(".json") for n in names}, "case directory membership")
    require(manifest["source_revision"] == lock["source_revision"] and manifest["cpu"] == 4,
            "source or CPU metadata")
    for key, file in (("runner_sha256", "run.py"), ("adapter_sha256", "reference.py")):
        require(manifest[key] == digest(HERE / file), f"{file} changed")
    reconstructed = []
    for name in names:
        folder = root / name.removesuffix(".json")
        hashes = json.loads((folder / "hashes.json").read_text())
        expected_files = {name, "lean.jsonl", "lean.stderr", "reference.stdout", "reference.stderr"}
        require(set(hashes) == expected_files, f"{name}: file inventory")
        for file, expected_hash in hashes.items():
            require(digest(folder / file) == expected_hash, f"{name}: changed {file}")
        require(hashes[name] == lock["inputs"][name], f"{name}: input lock")
        expected = list(queries(folder / name))
        lean = native_records(folder / "lean.jsonl", expected)
        reference = reference_records(folder / "reference.stdout", expected, 0)
        for l, r in zip(lean, reference, strict=True):
            require(type(l["verdict"]) is bool and l["diagnostic"] is None, f"{name}: Lean non-verdict")
            require(type(r["reference_verdict"]) is bool, f"{name}: native non-verdict")
            require(l["verdict"] == r["reference_verdict"], f"{name}: disagreement")
            reconstructed.append(dict(input=name, packet=r["packet"], index=r["index"],
                lean=l["verdict"], reference=r["reference_verdict"],
                reference_status=r["reference_status"], diagnostic=l["diagnostic"],
                reference_exit=0))
    require(results == reconstructed, "result ledger differs from raw observations")
    require(manifest["queries"] == manifest["matches"] == len(results) and
            manifest["mismatches"] == manifest["nonverdicts"] == 0, "summary mismatch")
    return len(results)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", type=Path, default=HERE / "results-cpu4")
    args = parser.parse_args()
    print(f"Audited {audit(args.root)} matching saved verdicts")
