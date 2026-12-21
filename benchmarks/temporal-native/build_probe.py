"""Build a read-only automaton probe in a disposable copy of upstream."""
import argparse
from pathlib import Path
import shutil
import subprocess
import tempfile

from run import HERE, PIN


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    source, output = args.source.resolve(), args.output.resolve()
    git = ["git", "-C", str(source)]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != PIN:
        parser.error(f"Source must be at {PIN}")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"], text=True).strip():
        parser.error("Tracked source must be clean")
    if output.exists():
        parser.error("Output already exists")
    with tempfile.TemporaryDirectory(prefix="temporal-probe-") as temporary:
        copy = Path(temporary) / "source"
        subprocess.run(["git", "clone", "--quiet", "--no-hardlinks", str(source), str(copy)], check=True)
        subprocess.run(["git", "-C", str(copy), "checkout", "--quiet", "--detach", PIN], check=True)
        # Only the disposable copy exposes the upstream automaton representation.
        (copy / "src/automata.mli").unlink()
        shutil.copy2(HERE / "NativeAutomaton.ml", copy / "src/native_probe.ml")
        subprocess.run(["ocamlbuild", "-use-ocamlfind", "-r", "src/native_probe.native"],
                       cwd=copy, check=True)
        with output.open("xb") as stream, (copy / "_build/src/native_probe.native").open("rb") as binary:
            shutil.copyfileobj(binary, stream)
        output.chmod(0o755)


if __name__ == "__main__":
    main()
