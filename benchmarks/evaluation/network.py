"""Independent finite network workloads for full-history equivalence."""
from pathlib import Path
import hashlib
import json
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "benchmarks/full"))
from run import main, seq, union, star, write, test, input_text

HERE = Path(__file__).resolve().parent


def workloads():
    # Each hop tests the current location, writes the next location and records it.
    def hop(src, dst):
        return seq(test(src), write(dst), "dup")

    for name, edges, dest in (
        ("diamond", [(0, 1), (0, 2), (1, 3), (2, 3)], 3),
        ("ring", [(0, 1), (1, 2), (2, 0)], 2),
        ("fat-tree", [(0, 1), (0, 2), (1, 3), (1, 4), (2, 3), (2, 4)], 4),
        ("failover", [(0, 1), (1, 3), (0, 2), (2, 3), (3, 1)], 3),
    ):
        links = [hop(a, b) for a, b in edges]
        walk = seq(test(0), star(union(*links)), test(dest))
        reordered = seq(test(0), star(union(*reversed(links))), test(dest))
        erased = seq(test(0), star(union(*(seq(test(a), write(b)) for a, b in edges))), test(dest))
        yield name + "-reorder", "independent topology", 1, 5, walk, reordered, True
        yield name + "-erase", "independent topology", 1, 5, walk, erased, False


def lock_rows():
    return [dict(case=name, sha256=hashlib.sha256(input_text(d,n,p,q).encode()).hexdigest(),
                 expected=e) for name, _, d,n,p,q,e in workloads()]


def locked(_):
    if lock_rows() != json.loads((HERE / "network-lock.json").read_text()):
        raise ValueError("Network workload differs from lock")
    yield from workloads()


if __name__ == "__main__":
    main(locked, default_regions=True)
