"""Deterministic held-out stack-free policies and a finite relational oracle."""
import random

VALUES = 3


def relation(expr: list) -> frozenset[tuple[int, int]]:
    op, *args = expr
    identity = frozenset((x, x) for x in range(VALUES))
    if op == "zero":
        return frozenset()
    if op == "one":
        return identity
    if op == "test":
        return frozenset({(args[0], args[0])})
    if op == "assign":
        return frozenset((x, args[0]) for x in range(VALUES))
    if op == "union":
        return relation(args[0]) | relation(args[1])
    if op == "seq":
        a, b = map(relation, args)
        return frozenset((x, z) for x, y in a for w, z in b if y == w)
    if op == "star":
        edge = relation(args[0])
        result = identity | edge
        while True:
            extended = result | frozenset(
                (x, z) for x, y in result for w, z in edge if y == w)
            if extended == result:
                return result
            result = extended
    raise ValueError(op)


def cases() -> list[tuple[str, list, list]]:
    rng = random.Random(20261220)

    def expression(depth: int) -> list:
        if depth == 0 or rng.random() < 0.30:
            op = rng.choice(("zero", "one", "test", "assign"))
            return [op, rng.randrange(VALUES)] if op in ("test", "assign") else [op]
        op = rng.choice(("union", "seq", "star"))
        return [op, expression(depth - 1)] if op == "star" else [
            op, expression(depth - 1), expression(depth - 1)]

    result = []
    for index in range(30):
        a = expression(3 + index % 2)
        if index % 3 == 0:
            b = ["union", a, a]
        elif index % 3 == 1:
            b = ["seq", ["one"], a]
        else:
            b = expression(3 + index % 2)
        result.append((f"held-{index:02d}", a, b))
    return result


HELDOUT = cases()
HELDOUT_EXPECTED = {name: relation(a) == relation(b) for name, a, b in HELDOUT}
