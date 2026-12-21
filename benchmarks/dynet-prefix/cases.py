"""Finite packet-prefix workloads and an independent relational oracle."""
from itertools import product


def test(field: int, value: int) -> tuple:
    return ("test", field, value)


def write(field: int, value: int) -> tuple:
    return ("set", field, value)


def seq(*terms: tuple) -> tuple:
    if not terms:
        return ("one",)
    result = terms[0]
    for term in terms[1:]:
        result = ("seq", result, term)
    return result


def union(*terms: tuple) -> tuple:
    if not terms:
        return ("zero",)
    result = terms[0]
    for term in terms[1:]:
        result = ("union", result, term)
    return result


def star(term: tuple) -> tuple:
    return ("star", term)


def relation(term: tuple, fields: int, values: int) -> set[tuple]:
    packets = list(product(range(values), repeat=fields))
    identity = {(p, p) for p in packets}

    def compose(a: set[tuple], b: set[tuple]) -> set[tuple]:
        right = {}
        for x, y in b:
            right.setdefault(x, set()).add(y)
        return {(x, z) for x, y in a for z in right.get(y, ())}

    def visit(t: tuple) -> set[tuple]:
        op, *args = t
        if op == "zero":
            return set()
        if op == "one":
            return identity
        if op == "test":
            f, v = args
            return {(p, p) for p in packets if p[f] == v}
        if op == "set":
            f, v = args
            return {(p, p[:f] + (v,) + p[f + 1:]) for p in packets}
        if op == "union":
            return visit(args[0]) | visit(args[1])
        if op == "seq":
            return compose(visit(args[0]), visit(args[1]))
        if op == "star":
            edge = visit(args[0])
            result = identity | edge
            while True:
                updated = result | compose(result, edge)
                if updated == result:
                    return result
                result = updated
        raise ValueError(op)

    return visit(term)


def postfix(term: tuple) -> str:
    op, *args = term
    if op in ("test", "set"):
        return f"{op}:{args[0]}:{args[1]}"
    if op in ("one", "zero"):
        return op
    return " ".join([*(postfix(t) for t in args), op])


def cases() -> list[tuple[str, int, int, tuple, tuple]]:
    x, y, z = test(0, 0), test(1, 1), test(2, 2)
    a, b, c = write(0, 1), write(1, 0), write(2, 2)
    hop = union(seq(test(0, 0), write(0, 1)),
                seq(test(0, 1), write(0, 2)),
                seq(test(0, 2), write(0, 0)))
    return [
        ("independent-writes", 2, 3, seq(a, b), seq(b, a)),
        ("dependent-writes", 2, 3, seq(a, x), seq(x, a)),
        ("guard-commutation", 3, 3, seq(x, y, z), seq(z, x, y)),
        ("guard-distribution", 2, 3, seq(union(x, y), a),
         union(seq(x, a), seq(y, a))),
        ("cycle-unfold", 2, 3, star(hop), union(("one",), seq(hop, star(hop)))),
        ("cycle-delete", 2, 3, star(hop), ("one",)),
        ("guarded-cycle", 2, 3, seq(x, star(hop)), seq(x, union(("one",), hop, seq(hop, hop)))),
        ("parallel-fields", 3, 3, seq(union(a, x), union(b, y), union(c, z)),
         union(*(seq(i, j, k) for i in (a, x) for j in (b, y) for k in (c, z)))),
        ("same-final", 3, 3, seq(a, b, c), seq(c, b, a)),
        ("different-field", 3, 3, seq(x, b), seq(x, c)),
        ("empty-loop", 2, 3, star(seq(x, test(0, 1))), ("one",)),
        ("loop-guard", 2, 3, seq(star(hop), y), seq(y, star(hop))),
    ]
