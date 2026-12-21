"""Audit phase observations, verdicts and provenance without executing tools."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import statistics
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "benchmarks/stackat-scoped"))
from cases import expected as scoped_expected
sys.path.insert(0, str(ROOT / "benchmarks/stackat"))
from timing_cases import EXPECTED as stack_expected

TEMPORAL = {"two": False, "nested": False, "previous-miss": True, "loop": False}


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def require(ok, message):
    if not ok:
        raise ValueError(message)


def csv_rows(path):
    with path.open(newline="") as stream:
        return list(csv.DictReader(stream))


def audit(folder):
    m = json.loads((folder / "manifest.json").read_text())
    require((m["cpu"], m["warmup"], m["samples"]) == (4, 1, 3), "protocol")
    require(set(m["files"]) == {"lean.csv", "native-inputs.json", "render.json", "native.json",
                                "katch-inputs.tsv", "katch.csv"}, "output inventory")
    for name, digest in m["files"].items():
        require(sha(folder / name) == digest, f"changed output: {name}")
    for name, digest in m["sources"].items():
        require(sha(ROOT / name) == digest, f"changed source: {name}")
    scoped = scoped_expected()
    require(m["scoped_expected"] == scoped, "scoped oracle")
    lean = csv_rows(folder / "lean.csv")
    want = {(suite, name, i) for suite, names in (("scoped", scoped), ("temporal", TEMPORAL))
            for name in names for i in range(3)}
    keys = [(r["suite"], r["case"], int(r["sample"])) for r in lean]
    require(len(keys) == len(want) and set(keys) == want, "Lean samples")
    for r in lean:
        expected = (scoped if r["suite"] == "scoped" else TEMPORAL)[r["case"]]
        require(r["verdict"] == str(expected).lower(), "Lean verdict")
        require(all(int(r[k]) >= 0 for k in ("guard_ns", "compile_ns", "direction_ns", "check_ns")), "Lean timing")
    native = json.loads((folder / "native.json").read_text())
    keys = [(r["case"], r["sample"]) for r in native]
    require(len(keys) == len(scoped)*3 and set(keys) == {(c, i) for c in scoped for i in range(3)}, "native samples")
    for r in native:
        require(r["verdict"] is scoped[r["case"]], "native verdict")
        require(all(r[k] >= 0 for k in ("parse_ns", "check_ns", "automata_ns", "witness_ns", "other_ns")), "native timing")
        require(r["check_ns"] == sum(r[k] for k in ("automata_ns", "witness_ns", "other_ns")), "native phase sum")
    katch = csv_rows(folder / "katch.csv")
    old = ROOT / "benchmarks/stackat/results-three-way"
    old_manifest = json.loads((old / "manifest.json").read_text())
    require(sha(folder / "katch-inputs.tsv") == old_manifest["inputs_sha256"], "KATch input lock")
    names = [line.split("\t")[0] for line in (folder / "katch-inputs.tsv").read_text().splitlines()]
    keys = [(r["case"], int(r["sample"])) for r in katch]
    require(len(keys) == len(names)*3 and set(keys) == {(c, i) for c in names for i in range(3)}, "KATch samples")
    for r in katch:
        require(r["verdict"] == str(stack_expected[r["case"]]).lower(), "KATch verdict")
        require(all(int(r[k]) >= 0 for k in ("cache_ns", "parse_ns", "check_ns")), "KATch timing")
    return len(lean), len(native), len(katch)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("folder", type=Path, nargs="?", default=HERE / "cpu4")
    args = p.parse_args()
    print("Verified Lean, native and KATch samples:", *audit(args.folder))
