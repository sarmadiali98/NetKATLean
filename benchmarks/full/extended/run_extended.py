#!/usr/bin/env python3
"""Replay the separate extended full-history corpus."""

from collections.abc import Iterator
import hashlib
import json
from pathlib import Path
import re
import sys
from typing import TypedDict

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from run import KATCH_REVISION, input_text, main, star, union, write

Case = tuple[str, str, int, int, str, str, bool]


class UpstreamAssertion(TypedDict):
    line: int
    sha256: str


ATOM = re.compile(r"@([a-z])(?:=(\d+)\?+|←(\d+))")
TOKEN = re.compile(r"@[a-z](?:=\d+\?+|←\d+)|[εδ∅⋅∪⋆()]|\s+")


def postfix(expr: str, fields: list[str]) -> str:
    """Parse only the direct NetKAT syntax used by the locked assertions."""
    matches = TOKEN.findall(expr)
    if "".join(matches) != expr:
        raise ValueError(f"Unsupported NetKAT expression: {expr}")
    tokens = [token for token in matches if not token.isspace()]
    result: list[str] = []
    operators: list[str] = []
    precedence = {"(": 0, "∪": 1, "⋅": 2}
    operation = {"∪": "union", "⋅": "seq"}
    expect_atom = True
    for token in tokens:
        if expect_atom and token == "(":
            operators.append(token)
        elif expect_atom and (token in "εδ∅" or token.startswith("@")):
            if match := ATOM.fullmatch(token):
                field, test_value, write_value = match.groups()
                value = int(test_value or write_value)
                result.append(f"{'test' if test_value else 'set'}:{fields.index(field)}:{value}")
            else:
                result.append({"ε": "one", "δ": "dup", "∅": "zero"}[token])
            expect_atom = False
        elif not expect_atom and token == "⋆":
            result.append("star")
        elif not expect_atom and token == ")":
            while operators and operators[-1] != "(":
                result.append(operation[operators.pop()])
            if not operators:
                raise ValueError(f"Unmatched closing parenthesis: {expr}")
            operators.pop()
        elif not expect_atom and token in operation:
            while operators and precedence[operators[-1]] >= precedence[token]:
                result.append(operation[operators.pop()])
            operators.append(token)
            expect_atom = True
        else:
            raise ValueError(f"Unexpected token {token}: {expr}")
    if expect_atom or "(" in operators:
        raise ValueError(f"Incomplete NetKAT expression: {expr}")
    return " ".join(result + [operation[token] for token in reversed(operators)])


def cases(checkout: Path) -> Iterator[Case]:
    lock = json.loads((HERE / "corpus.json").read_text())
    if lock["katch_commit"] != KATCH_REVISION:
        raise ValueError("Extended corpus uses a different KATch revision")
    for case, locked in zip(unlocked_cases(checkout, lock["upstream"]), lock["workload"], strict=True):
        name, source, fields, values, p, q, expected = case
        sha256 = hashlib.sha256(input_text(fields, values, p, q).encode()).hexdigest()
        if (name, source, sha256, expected) != (
            locked["case"], locked["source"], locked["sha256"], locked["expected"]
        ):
            raise ValueError(f"Extended corpus input differs from lock: {name}")
        yield case


def unlocked_cases(checkout: Path, upstream: list[UpstreamAssertion]) -> Iterator[Case]:
    source = "nkpl/tests/fuzz100k.nkpl"
    lines = (checkout / source).read_text().splitlines()
    for entry in upstream:
        number = entry["line"]
        assertion = lines[number - 1]
        if hashlib.sha256(assertion.encode()).hexdigest() != entry["sha256"]:
            raise ValueError(f"Changed upstream assertion at {source}:{number}")
        left, right = assertion.removeprefix("check ").split("≡")
        fields = sorted(set(re.findall(r"@([a-z])", assertion)))
        constants = [int(a or b) for _, a, b in ATOM.findall(assertion)]
        # Include every named constant and a representative for all other values.
        values = max(constants) + 2
        p, q = (postfix(expr, fields) for expr in (left, right))
        name = f"fuzz100k-{number}"
        label = f"{source}:{number}"
        yield name, label, len(fields), values, p, q, True
        erased = " ".join("one" if token == "dup" else token for token in p.split())
        yield f"{name}-erase-dup", f"{label}, generated right operand", len(fields), values, p, erased, False
    for values in (4, 8, 16):
        writes = [write(v) for v in range(values)]
        p = star(union(*writes, "dup"))
        yield f"matrix-{values}-reorder", "generated", 1, values, p, star(union("dup", *reversed(writes))), True
        yield f"matrix-{values}-missing", "generated", 1, values, p, star(union("dup", *writes[:-1])), False


if __name__ == "__main__":
    # The parent runner keeps the default 20-case corpus and CLI unchanged.
    main(cases, default_regions=True)
