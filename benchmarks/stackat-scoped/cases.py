"""Well-bracketed field saves, with an independent finite relational oracle."""

ONE = ("one",)
ZERO = ("zero",)


def base(op: str, value: int) -> tuple:
    return ("base", (op, value))


def save(a: tuple) -> tuple:
    return ("save", a)


def seq(a: tuple, b: tuple) -> tuple:
    return ("seq", a, b)


def union(a: tuple, b: tuple) -> tuple:
    return ("union", a, b)


def star(a: tuple) -> tuple:
    return ("star", a)


def cases() -> list[tuple[str, tuple, tuple]]:
    one = ("base", ONE)
    zero = ("base", ZERO)
    w0, w1, w2 = (base("assign", i) for i in range(3))
    t0, t1, t2 = (base("test", i) for i in range(3))
    return [
        ("restore-write", save(w2), one),
        ("restore-test", save(seq(w2, t2)), one),
        ("blocked-test", save(seq(w2, t1)), zero),
        ("input-test", save(seq(t0, w2)), t0),
        ("nested-restore", save(save(w1)), one),
        ("nested-guard", save(seq(w1, save(seq(w2, t2)))), one),
        ("nested-blocked", save(seq(w1, save(t2))), zero),
        ("choice", save(union(t0, t1)), union(t0, t1)),
        ("sequence", seq(save(w0), w1), w1),
        ("star-save", star(save(w2)), one),
        ("star-guard", star(save(seq(w2, t1))), one),
        ("different", save(seq(t0, w2)), t1),
    ]


def relation(a: tuple) -> set[tuple[int, int]]:
    """Evaluate field behavior on 0..2. Saves restore the entry field."""
    op, *args = a
    identity = {(v, v) for v in range(3)}
    if op == "base":
        tag, *values = args[0]
        if tag == "one":
            return identity
        if tag == "zero":
            return set()
        if tag == "test":
            return {(values[0], values[0])}
        if tag == "assign":
            return {(v, values[0]) for v in range(3)}
    if op == "save":
        return {(x, x) for x, _ in relation(args[0])}
    if op == "union":
        return relation(args[0]) | relation(args[1])
    if op == "seq":
        a_rel, b_rel = relation(args[0]), relation(args[1])
        return {(x, z) for x, y in a_rel for w, z in b_rel if y == w}
    if op == "star":
        edges = relation(args[0])
        result = identity
        while True:
            extended = result | {(x, z) for x, y in result for w, z in edges if y == w}
            if extended == result:
                return result
            result = extended
    raise ValueError(a)


def expected() -> dict[str, bool]:
    return {name: relation(a) == relation(b) for name, a, b in cases()}
