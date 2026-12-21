"""Compare the certified stack-free checker with the PLDI StacKAT artifact."""
from __future__ import annotations

import hashlib
import json
import pathlib
import subprocess
import tempfile
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
URL = "https://zenodo.org/api/records/15464342/files/stackatv1.html/content"
SHA256 = "8b1b64e088b799d6bcca4191687e06c988c4c0afa295334c08b18bf873ee34be"
# Each expression is also rendered into Lean, keeping the two inputs aligned.
CASES = [
    ("identity-star", ["star", ["one"]], ["one"]),
    ("drop-star", ["star", ["zero"]], ["one"]),
    ("write-idempotent", ["seq", ["assign", 0], ["assign", 0]], ["assign", 0]),
    ("write-order", ["seq", ["assign", 0], ["assign", 1]], ["assign", 1]),
    ("test-write", ["seq", ["test", 0], ["assign", 1]], ["assign", 1]),
    ("test-identity", ["seq", ["test", 0], ["test", 0]], ["test", 0]),
    ("choice-order", ["union", ["assign", 0], ["assign", 1]],
     ["union", ["assign", 1], ["assign", 0]]),
    ("different-writes", ["assign", 0], ["assign", 1]),
]


STACK_CASES = [
    ("push-pop-zero", "push(0) pop(0)", "1",
     "Equivalent (Expr.seq (.push 0) (.pop 0) : Expr (Fin 1) (Fin 2)) .one",
     "push_pop 0"),
    ("push-pop-one", "push(1) pop(1)", "1",
     "Equivalent (Expr.seq (.push 1) (.pop 1) : Expr (Fin 1) (Fin 2)) .one",
     "push_pop 1"),
    ("push-pop-mismatch", "push(0) pop(1)", "0",
     "Equivalent (Expr.seq (.push 0) (.pop 1) : Expr (Fin 1) (Fin 2)) .zero",
     "push_pop_different (by decide)"),
]


def lean_expr(e: list) -> str:
    tag, *args = e
    if tag in ("zero", "one"):
        return f"(.{tag} : L)"
    if tag in ("test", "assign"):
        return f"(.{tag} 0 {args[0]} : L)"
    return f"(.{tag} {' '.join(lean_expr(a) for a in args)} : L)"


def native_expr(e: list) -> str:
    tag, *args = e
    if tag in ("zero", "one"):
        return "0" if tag == "zero" else "1"
    if tag in ("test", "assign"):
        return f"f{'==' if tag == 'test' else ':='}{args[0]}"
    if tag == "star":
        return f"({native_expr(args[0])})*"
    separator = " + " if tag == "union" else " "
    return f"({native_expr(args[0])}){separator}({native_expr(args[1])})"


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="stackat-compare-") as directory:
        tmp = pathlib.Path(directory)
        with urllib.request.urlopen(URL) as response:
            artifact = response.read()
        if hashlib.sha256(artifact).hexdigest() != SHA256:
            raise ValueError("StacKAT artifact hash mismatch")
        html = tmp / "stackatv1.html"
        html.write_bytes(artifact)
        native = json.loads(subprocess.check_output(
            ["node", str(pathlib.Path(__file__).with_name("native.js")), str(html)],
            input=json.dumps([(native_expr(a), native_expr(b)) for _, a, b in CASES]
                             + [(a, b) for _, a, b, _, _ in STACK_CASES]),
            text=True,
        ))
        source = ["import NetKATLean.StacKAT", "open StacKAT",
                  "abbrev L := Local (Fin 1) (Fin 2)", "def main : IO Unit := do"]
        for _, a, b in CASES:
            source.append(f"  IO.println (Local.check {lean_expr(a)} {lean_expr(b)})")
        for _, _, _, statement, proof in STACK_CASES:
            source.append(f"  let _cert : {statement} := {proof}")
            source.append('  IO.println "true"')
        path = tmp / "Compare.lean"
        path.write_text("\n".join(source) + "\n")
        output = subprocess.check_output(
            ["lake", "env", "lean", "--run", str(path)], cwd=ROOT / "lean", text=True,
        ).splitlines()
        if len(output) != len(CASES) + len(STACK_CASES) or len(native) != len(output):
            raise ValueError("Unexpected result count")
        names = [case[0] for case in CASES + STACK_CASES]
        for name, lean, ref in zip(names, output, native):
            if lean not in ("true", "false") or (lean == "true") != ref:
                raise ValueError(f"{name}: Lean {lean}, native {ref}")
            print(f"{name},{lean}")


if __name__ == "__main__":
    main()
