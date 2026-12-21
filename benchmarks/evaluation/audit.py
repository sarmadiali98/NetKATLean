"""Audit E1 snapshots and full-history timing ledgers offline."""
import csv
import hashlib
import json
from pathlib import Path
import statistics

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
RUN = HERE / "e1"


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> None:
    snapshot = json.loads((RUN / "snapshot.json").read_text())
    for name, digest in snapshot["files"].items():
        if sha(ROOT / name) != digest:
            raise ValueError(f"Source changed: {name}")
    for suite, count in (("full", 20), ("extended", 14), ("network", 8)):
        folder = RUN / suite
        manifest = json.loads((folder / "manifest.json").read_text())
        if (manifest["cpu"], manifest["warmup_per_case_katch"],
            manifest["samples_per_engine_case"], len(manifest["workload"])) != (4, 150, 7, count):
            raise ValueError(f"{suite}: protocol")
        if suite == "network":
            lock = json.loads((HERE / "network-lock.json").read_text())
            if [(w["case"], w["sha256"], w["expected"]) for w in manifest["workload"]] != [
                    (w["case"], w["sha256"], w["expected"]) for w in lock]:
                raise ValueError("Network lock differs")
        rows = list(csv.DictReader((folder / "observations.csv").open()))
        expected = {w["case"]: w for w in manifest["workload"]}
        for name, case in expected.items():
            if sha(folder / "inputs" / f"{name}.postfix") != case["sha256"]:
                raise ValueError(f"{suite}: input {name}")
        seen = set()
        for row in rows:
            key = row["case"], row["engine"], int(row["sample"])
            if key in seen or key[0] not in expected or key[1] not in manifest["engines"] or not 1 <= key[2] <= 7:
                raise ValueError(f"{suite}: duplicate or unexpected observation")
            seen.add(key)
            if row["verdict"].lower() != str(expected[key[0]]["expected"]).lower():
                raise ValueError(f"{suite}: verdict")
        if len(seen) != count * len(manifest["engines"]) * 7:
            raise ValueError(f"{suite}: missing observations")
        summary = list(csv.DictReader((folder / "summary.csv").open()))
        for row in summary:
            for engine in manifest["engines"]:
                samples = [int(r["check_ns"]) for r in rows if r["case"] == row["case"] and r["engine"] == engine]
                if statistics.median(samples) != float(row[f"{engine}_median_ns"]):
                    raise ValueError(f"{suite}: median")
        if len(summary) != count:
            raise ValueError(f"{suite}: summary count")
        print(f"{suite}: {count} cases, {len(rows)} observations verified")


if __name__ == "__main__":
    main()
