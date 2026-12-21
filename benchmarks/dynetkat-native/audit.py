"""Audit the portable Campaign D ledger and optionally its original logs."""
import argparse
from collections import defaultdict
import hashlib
import json
import math
from pathlib import Path
import statistics

HERE = Path(__file__).resolve().parent / "campaign-d"
HASHES = {
    "attempts.jsonl": "2b4fa69d843f5d5d7c39c3b39579035844657111ea2e2c41f8e19656a577572f",
    "manifest.json": "a79f37cf744a640ed625527880bc107cdca7109e47b866d4039a2c05e0c43615",
}


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def audit(archive: Path | None = None, inputs_root: Path | None = None) -> dict:
    for name, expected in HASHES.items():
        if sha(HERE / name) != expected:
            raise ValueError(f"Historical evidence hash differs: {name}")
    manifest = json.loads((HERE / "manifest.json").read_text())
    records = [json.loads(line) for line in (HERE / "attempts.jsonl").read_text().splitlines()]
    inputs = {(r["pods"], r["group"]): r for r in manifest["inputs"]}
    schedule = {r["id"]: r for r in manifest["schedule"]}
    if len(inputs) != 24 or len(schedule) != 300 or len(records) != 300:
        raise ValueError("Unexpected campaign size")
    if len({r["id"] for r in records}) != len(records) or set(schedule) != {r["id"] for r in records}:
        raise ValueError("Missing or duplicate execution blocks")
    if inputs_root:
        for item in inputs.values():
            path = inputs_root / Path(item["input"]).name
            if sha(path) != item["input_sha256"]:
                raise ValueError(f"Input hash differs: {path}")
    grouped = defaultdict(list)
    long_invocations = 0
    for row in records:
        spec = schedule[row["id"]]
        if any(row[k] != spec[k] for k in ("rep", "pods", "block", "groups", "order")):
            raise ValueError(f"Schedule mismatch: {row['id']}")
        if row["status"] != "valid" or set(row["tools"]) != {"lean", "reference"}:
            raise ValueError(f"Invalid block: {row['id']}")
        grouped[row["pods"], row["block"]].append(row)
        for tool, result in row["tools"].items():
            if result["exit"] != 0 or result["status"] != "valid":
                raise ValueError(f"Invalid invocation: {row['id']} {tool}")
            if not math.isclose((result["stop_ns"] - result["start_ns"]) / 1e9,
                                result["wall_s"], abs_tol=1e-7):
                raise ValueError(f"Wall time mismatch: {row['id']} {tool}")
            long_invocations += bool(result["crossed_300s"])
            for group in row["groups"]:
                item = inputs[row["pods"], group]
                path = item["input"]
                if result["verdicts"].get(path) != item["expected"]:
                    raise ValueError(f"Verdict mismatch: {row['id']} {tool} {group}")
                if result["phases_s"][path] <= 0:
                    raise ValueError(f"Invalid check time: {row['id']} {tool}")
            if archive:
                folder = archive / "attempts" / Path(row["log_dir"]).name / tool
                for stream, expected in result["log_hashes"].items():
                    if sha(folder / stream) != expected:
                        raise ValueError(f"Log hash differs: {folder / stream}")
    raw_ratios, check_ratios = [], []
    for (pods, block), rows in grouped.items():
        rows.sort(key=lambda row: row["rep"])
        if [r["rep"] for r in rows] != list(range(1, 11)):
            raise ValueError(f"Invalid repetitions: {pods} {block}")
        if block != "shared":
            ratios = [r["tools"]["reference"]["wall_s"] / r["tools"]["lean"]["wall_s"] for r in rows]
            raw_ratios.append(statistics.median(ratios))
        else:
            for (p, group), item in inputs.items():
                if p != pods:
                    continue
                path = item["input"]
                ratios = [r["tools"]["reference"]["phases_s"][path] /
                          r["tools"]["lean"]["phases_s"][path] for r in rows]
                check_ratios.append(statistics.median(ratios))
    if len(raw_ratios) != 24 or len(check_ratios) != 24:
        raise ValueError("Configuration count differs")
    return dict(blocks=len(records), observations=sum(2 * len(r["groups"]) for r in records),
                long_invocations=long_invocations, raw_geomean=statistics.geometric_mean(raw_ratios),
                check_geomean=statistics.geometric_mean(check_ratios))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path, help="Original main-modern directory")
    parser.add_argument("--inputs-root", type=Path, help="Directory containing generated input JSON files")
    args = parser.parse_args()
    print(json.dumps(audit(args.archive, args.inputs_root), indent=2))
