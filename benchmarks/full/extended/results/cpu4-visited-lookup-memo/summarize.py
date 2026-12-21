#!/usr/bin/env python3
"""Summarize structurally identified union operands in the debugger trace."""
from collections import Counter
import json
from pathlib import Path

events = json.loads((Path(__file__).parent / "trace.json").read_text())
for kind, context in (("union", "outer"), ("insert_union", "outer"), ("insert_union", "silent")):
    operands = [tuple(e["operands"]) for e in events if e["kind"] == kind and e["context"] == context]
    selected = [x for x in operands if len(x) > 1 and (kind == "union" or x[0] != x[1])]
    counts = Counter(selected)
    print(kind, context, "calls", len(operands), "selected", len(selected),
          "distinct", len(counts), "repeats", len(selected) - len(counts))
