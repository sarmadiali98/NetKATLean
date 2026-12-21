"""Past-time policies for differential testing of the pinned native compiler."""
from itertools import product

TRUE = ("true",)


def atom(value: int) -> tuple:
    return ("atom", value)


def neg(a: tuple) -> tuple:
    return ("neg", a)


def previous(a: tuple) -> tuple:
    return ("previous", a)


def ever(a: tuple) -> tuple:
    return ("ever", a)


def both(a: tuple, b: tuple) -> tuple:
    return ("both", a, b)


def seq(*terms: tuple) -> tuple:
    if not terms:
        return ("id",)
    result = terms[0]
    for term in terms[1:]:
        result = ("seq", result, term)
    return result


def choice(a: tuple, b: tuple) -> tuple:
    return ("choice", a, b)


def write(value: int) -> tuple:
    return ("write", value)


def guard(a: tuple) -> tuple:
    return ("guard", a)


def star(a: tuple) -> tuple:
    return ("star", a)


def cases() -> list[tuple[str, tuple, int]]:
    z, o, t = atom(0), atom(1), atom(2)
    start = neg(previous(TRUE))
    always = lambda a: neg(ever(neg(a)))
    return [
        ("current-match", guard(z), 0),
        ("current-miss", guard(z), 1),
        ("previous-initial", guard(previous(TRUE)), 0),
        ("start-initial", guard(start), 2),
        ("previous-write", seq(write(1), guard(previous(z))), 0),
        ("previous-mismatch", seq(write(1), guard(previous(o))), 0),
        ("nested-previous", seq(write(1), write(2), guard(previous(previous(z)))), 0),
        ("same-write-snapshot", seq(write(0), guard(previous(z))), 0),
        ("ever-earlier", seq(write(1), write(2), guard(ever(z))), 0),
        ("ever-missing", seq(write(1), write(2), guard(ever(z))), 1),
        ("always-held", seq(write(0), write(0), guard(always(z))), 0),
        ("always-broken", seq(write(1), write(0), guard(always(z))), 0),
        ("conjunction", seq(write(1), guard(both(o, previous(z)))), 0),
        ("choice-witness", seq(choice(write(1), write(2)), guard(previous(z)), guard(t)), 0),
        ("choice-blocked", seq(choice(write(1), write(2)), guard(previous(o))), 0),
        ("loop-reaches", seq(star(write(1)), guard(ever(o))), 0),
        ("loop-unreachable", seq(star(write(1)), guard(ever(t))), 0),
        ("loop-previous", seq(star(write(1)), guard(both(o, previous(z)))), 0),
    ]


def formulas(policy: tuple) -> set[tuple]:
    op, *args = policy
    if op == "guard":
        result = set()
        def add(f):
            if f in result:
                return
            result.add(f)
            for child in f[1:]:
                if isinstance(child, tuple):
                    add(child)
        add(args[0])
        return result
    return set().union(*(formulas(a) for a in args if isinstance(a, tuple)))


def accepts(policy: tuple, initial: int) -> bool:
    """Exact finite monitor reachability, including arbitrary finite iteration."""
    fs = sorted(formulas(policy), key=repr)
    positions = {f: i for i, f in enumerate(fs)}
    empty = (False,) * len(fs)

    def advance(old: tuple[bool, ...], value: int) -> tuple[bool, ...]:
        def evaluate(f: tuple) -> bool:
            op, *args = f
            if op == "true":
                return True
            if op == "atom":
                return value == args[0]
            if op == "neg":
                return not evaluate(args[0])
            if op == "both":
                return evaluate(args[0]) and evaluate(args[1])
            if op == "previous":
                return old[positions[args[0]]]
            if op == "ever":
                return evaluate(args[0]) or old[positions[f]]
            raise ValueError(op)
        return tuple(evaluate(f) for f in fs)

    def run(p: tuple, state: tuple[int, tuple[bool, ...]]) -> set[tuple]:
        value, memory = state
        op, *args = p
        if op == "id":
            return {state}
        if op == "write":
            return {(args[0], advance(memory, args[0]))}
        if op == "guard":
            return {state} if memory[positions[args[0]]] else set()
        if op == "choice":
            return run(args[0], state) | run(args[1], state)
        if op == "seq":
            return set().union(*(run(args[1], mid) for mid in run(args[0], state)))
        if op == "star":
            reached, todo = {state}, [state]
            while todo:
                for nxt in run(args[0], todo.pop()) - reached:
                    reached.add(nxt)
                    todo.append(nxt)
            return reached
        raise ValueError(op)

    return bool(run(policy, (initial, advance(empty, initial))))


def heldout_cases() -> list[tuple[str, tuple, int]]:
    """Generate a fixed, unfiltered held-out corpus of small temporal programs."""
    import random

    rng = random.Random(20261220)
    atoms = [atom(i) for i in range(3)]
    guards = atoms + [previous(a) for a in atoms] + [ever(a) for a in atoms]
    guards += [neg(previous(a)) for a in atoms]
    guards += [both(atoms[i], previous(atoms[(i + 1) % 3])) for i in range(3)]
    guards += [ever(previous(a)) for a in atoms]
    result = []
    for i in range(24):
        first, last = rng.choice(guards), rng.choice(guards)
        a, b = write(rng.randrange(3)), write(rng.randrange(3))
        middle = rng.choice((seq(a, b), choice(a, b), star(a),
                             star(choice(a, b)), seq(guard(first), a)))
        program = seq(middle, guard(last))
        result.append((f"held-{i:02d}", program, rng.randrange(3)))
    return result
