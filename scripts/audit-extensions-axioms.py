"""Check the assumptions of the public extension and checker theorems."""
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
THEOREMS = (
    "DyNetKAT.NetKAT.Full.regionCheck_eq_check",
    "TemporalNetKAT.temporalCheckAt_correct",
    "TemporalNetKAT.assertionAll_correct",
    "TemporalNetKAT.equivalenceAll_correct",
    "StacKAT.Local.guardedInt_check_correct",
    "StacKAT.Scoped.erase_correct",
    "StacKAT.Scoped.check_correct",
    "DyNetKAT.DyNetKAT.PacketPrefixCheck.check_correct",
)
ALLOWED = {"propext", "Classical.choice", "Quot.sound"}


def main() -> None:
    source = ("import NetKATLean.StacKAT\nimport NetKATLean.Temporal\n"
              "import DyNetKATLean.PacketPrefixCheck\n" +
              "".join(f"#print axioms {name}\n" for name in THEOREMS))
    with tempfile.TemporaryDirectory(prefix="extension-axioms-") as directory:
        path = Path(directory) / "Audit.lean"
        path.write_text(source)
        result = subprocess.run(["lake", "env", "lean", str(path)], cwd=ROOT / "lean",
                                check=True, capture_output=True, text=True)
    for name in THEOREMS:
        match = re.search(rf"'{re.escape(name)}' depends on axioms: \[([^\]]*)\]", result.stdout)
        if match:
            axioms = {item.strip() for item in match.group(1).split(",") if item.strip()}
            if axioms - ALLOWED:
                raise SystemExit(f"{name}: unexpected axioms {axioms - ALLOWED}")
        elif f"'{name}' does not depend on any axioms" not in result.stdout:
            raise SystemExit(f"Missing axiom report for {name}")
    print(f"Verified axiom dependencies for {len(THEOREMS)} public theorems")


if __name__ == "__main__":
    main()
