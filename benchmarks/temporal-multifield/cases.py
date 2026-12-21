"""Two-field temporal policies and their finite history-monitor oracle."""
def atom(field: int, value: int) -> tuple:
    return ("atom", field, value)


def previous(a: tuple) -> tuple:
    return ("previous", a)


def ever(a: tuple) -> tuple:
    return ("ever", a)


def both(a: tuple, b: tuple) -> tuple:
    return ("both", a, b)


def neg(a: tuple) -> tuple:
    return ("neg", a)


def test(a: tuple) -> tuple:
    return ("test", a)


def write(field: int, value: int) -> tuple:
    return ("write", field, value)


def seq(*terms: tuple) -> tuple:
    result = terms[0]
    for term in terms[1:]:
        result = ("seq", result, term)
    return result


def choice(a: tuple, b: tuple) -> tuple:
    return ("choice", a, b)


def star(a: tuple) -> tuple:
    return ("star", a)


def cases() -> list[tuple[str, tuple, tuple[int, int]]]:
    src0, src1, pt0, pt1 = atom(0, 0), atom(0, 1), atom(1, 0), atom(1, 1)
    return [
        ("current-both", test(both(src1, pt0)), (1, 0)),
        ("current-miss", test(both(src1, pt0)), (0, 0)),
        ("previous-other-field", seq(write(1, 1), test(previous(src0))), (0, 0)),
        ("previous-old-port", seq(write(0, 1), test(previous(pt0))), (0, 0)),
        ("previous-miss", seq(write(0, 1), test(previous(src1))), (0, 1)),
        ("nested-history", seq(write(0, 1), write(1, 1), test(previous(previous(src0)))), (0, 0)),
        ("ever-cross-field", seq(write(0, 1), write(1, 1), test(ever(both(src1, pt0)))), (0, 0)),
        ("ever-never", seq(write(0, 1), write(1, 1), test(ever(both(src0, pt1)))), (0, 0)),
        ("same-write", seq(write(1, 0), test(previous(pt0))), (1, 0)),
        ("branch-correlation", seq(choice(write(0, 1), write(1, 1)), test(both(src1, pt1))), (0, 0)),
        ("loop-cross-field", seq(star(write(0, 1)), test(both(src1, previous(pt0)))), (0, 0)),
        ("negative-history", seq(write(1, 1), test(neg(ever(src1)))), (0, 0)),
    ]


def accepts(policy: tuple, initial: tuple[int, int]) -> bool:
    formulas: set[tuple] = set()
    def collect_formula(f):
        if f not in formulas:
            formulas.add(f)
            for child in f[1:]:
                if isinstance(child, tuple):
                    collect_formula(child)
    def collect_policy(p):
        if p[0] == "test":
            collect_formula(p[1])
        else:
            for child in p[1:]:
                if isinstance(child, tuple):
                    collect_policy(child)
    collect_policy(policy)
    ordered = sorted(formulas, key=repr)
    index = {f: i for i, f in enumerate(ordered)}

    def advance(old, packet):
        def evaluate(f):
            op, *args = f
            if op == "atom":
                return packet[args[0]] == args[1]
            if op == "neg":
                return not evaluate(args[0])
            if op == "both":
                return evaluate(args[0]) and evaluate(args[1])
            if op == "previous":
                return old[index[args[0]]]
            if op == "ever":
                return evaluate(args[0]) or old[index[f]]
            raise ValueError(f)
        return tuple(evaluate(f) for f in ordered)

    def run(p, state):
        packet, memory = state
        op, *args = p
        if op == "test":
            return {state} if memory[index[args[0]]] else set()
        if op == "write":
            new = tuple(args[1] if i == args[0] else v for i, v in enumerate(packet))
            return {(new, advance(memory, new))}
        if op == "choice":
            return run(args[0], state) | run(args[1], state)
        if op == "seq":
            return set().union(*(run(args[1], mid) for mid in run(args[0], state)))
        if op == "star":
            seen, todo = {state}, [state]
            while todo:
                for nxt in run(args[0], todo.pop()) - seen:
                    seen.add(nxt)
                    todo.append(nxt)
            return seen
        raise ValueError(p)

    return bool(run(policy, (initial, advance((False,) * len(ordered), initial))))
