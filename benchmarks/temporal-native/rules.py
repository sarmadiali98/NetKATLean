"""Read the restricted port/state subset of the upstream compiler's rules."""
import re

FIELDS = {"pt", "state"}


def assignments(text: str, separator: str) -> dict[str, str]:
    result = {}
    if not text:
        return result
    for item in text.split(","):
        pieces = item.split(separator)
        if len(pieces) != 2:
            raise ValueError(f"Unsupported field expression: {item}")
        field, value = pieces
        if field not in FIELDS or field in result or not re.fullmatch(r"[A-Za-z0-9_]+", value):
            raise ValueError(f"Unsupported field expression: {item}")
        if field == "state" and not value.isdecimal():
            raise ValueError(f"Unsupported state: {value}")
        result[field] = value
    return result


def parse_rules(text: str) -> list[tuple[dict[str, str], list[dict[str, str]]]]:
    lines = text.splitlines()
    if len(lines) < 3 or not re.fullmatch(r"=+", lines[0]) or lines[-1] != lines[0]:
        raise ValueError("Missing rule table delimiters")
    result = []
    for line in lines[1:-1]:
        match = re.fullmatch(r"\[(.*?)\]\s+==>\s+(\S.*)", line)
        if not match:
            raise ValueError(f"Unsupported rule: {line}")
        tests, actions = match.groups()
        predicate = assignments(tests, "=")
        if actions == "drop":
            updates = []
        elif actions == "id":
            updates = [{}]
        elif re.fullmatch(r"\{\{[^{}]*\}(?:,\{[^{}]*\})*\}", actions):
            updates = [assignments(a, "<-") for a in re.findall(r"\{([^{}]*)\}", actions)]
        else:
            raise ValueError(f"Unsupported actions: {actions}")
        result.append((predicate, updates))
    return result


def accepts(rules: list[tuple[dict[str, str], list[dict[str, str]]]], initial: int) -> bool:
    """Reach the reserved output marker under first-match rule priority.

    The pinned upstream builder numbers its initial control state 1.
    Only port and compiler state can change in this restricted corpus.
    """
    todo = [(str(initial), "1")]
    reached = set(todo)
    while todo:
        port, state = todo.pop()
        if port == "accept":
            return True
        packet = {"pt": port, "state": state}
        for predicate, actions in rules:
            if all(packet[f] == v for f, v in predicate.items()):
                for action in actions:
                    out = packet | action
                    nxt = out["pt"], out["state"]
                    if nxt not in reached:
                        reached.add(nxt)
                        todo.append(nxt)
                break
    return False
