"""Stack-free policies supported by both the PLDI artifact and Lean."""

from compare import CASES

TIMING_CASES = CASES + [
    ("star-write", ["star", ["assign", 1]], ["union", ["one"], ["assign", 1]]),
    ("star-test", ["star", ["test", 0]], ["one"]),
    ("alternating-write", ["star", ["union", ["assign", 0], ["assign", 1]]],
     ["union", ["one"], ["union", ["assign", 0], ["assign", 1]]]),
    ("guarded-star", ["seq", ["test", 0], ["star", ["assign", 1]]],
     ["union", ["test", 0], ["seq", ["test", 0], ["assign", 1]]]),
    ("sequence-distribute", ["seq", ["union", ["test", 0], ["test", 1]], ["assign", 1]],
     ["union", ["seq", ["test", 0], ["assign", 1]], ["seq", ["test", 1], ["assign", 1]]]),
    ("star-difference", ["star", ["assign", 0]], ["star", ["assign", 1]]),
]

# Expected equivalence in the selected fragment.
EXPECTED = {
    "identity-star": True, "drop-star": True, "write-idempotent": True,
    "write-order": True, "test-write": False, "test-identity": True,
    "choice-order": True, "different-writes": False, "star-write": True,
    "star-test": True, "alternating-write": True, "guarded-star": True,
    "sequence-distribute": True, "star-difference": False,
}
