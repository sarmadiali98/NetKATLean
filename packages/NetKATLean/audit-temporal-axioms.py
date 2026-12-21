"""Reject unexpected axioms in the temporal public correctness theorems."""

from pathlib import Path
import re
import subprocess
import tempfile

THEOREMS = (
    "runMemory_correct",
    "code_simulates",
    "indexedCode_simulates",
    "uniformGuardCode_simulates",
    "sparseCode_simulates",
    "factoredCode_simulates",
    "factoredUpdate_out",
    "sparseUpdate_out",
    "uniformIndexed_simulates",
    "bundledCheckAt_correct",
    "uniformCode_simulates",
    "temporalCheckAt_correct",
    "assertionCheck_correct",
    "equivalenceCheckAt_correct",
    "assertionAll_correct",
    "equivalenceAll_correct",
    "sharedRead_correct",
    "sharedPolicy_correct",
    "sharedCheckAt_correct",
    "sharedGuardCheckAt_correct",
)
ALLOWED = {"propext", "Classical.choice", "Quot.sound"}


def main() -> None:
    source = "import NetKATLean.Temporal\n" + "".join(
        f"#print axioms TemporalNetKAT.{name}\n" for name in THEOREMS
    )
    with tempfile.TemporaryDirectory(prefix="temporal-axioms-") as directory:
        path = Path(directory) / "Audit.lean"
        path.write_text(source)
        result = subprocess.run(
            ["lake", "env", "lean", str(path)],
            check=True,
            capture_output=True,
            text=True,
        )
    for name in THEOREMS:
        qualified = f"TemporalNetKAT.{name}"
        match = re.search(
            rf"'{re.escape(qualified)}' depends on axioms: \[([^\]]*)\]",
            result.stdout,
        )
        if match:
            axioms = {item.strip() for item in match.group(1).split(",") if item.strip()}
            if axioms - ALLOWED:
                raise SystemExit(f"{qualified}: unexpected axioms {axioms - ALLOWED}")
        elif f"'{qualified}' does not depend on any axioms" not in result.stdout:
            raise SystemExit(f"Missing axiom report for {qualified}")
    regression = subprocess.run(
        ["lake", "env", "lean", "test_temporal_review.lean"],
        check=True, capture_output=True, text=True,
    )
    for name in ("TemporalReview.noRun", "TemporalReview.checkerRejects"):
        match = re.search(
            rf"'{re.escape(name)}' depends on axioms: \[([^\]]*)\]",
            regression.stdout,
        )
        if match:
            axioms = {item.strip() for item in match.group(1).split(",") if item.strip()}
            if axioms - ALLOWED:
                raise SystemExit(f"{name}: unexpected axioms {axioms - ALLOWED}")
        elif f"'{name}' does not depend on any axioms" not in regression.stdout:
            raise SystemExit(f"Missing axiom report for {name}")
    print(f"Verified axiom dependencies for {len(THEOREMS) + 2} temporal theorems")


if __name__ == "__main__":
    main()
