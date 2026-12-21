"""Build the multi-field probe in a disposable upstream checkout."""
import argparse
from pathlib import Path
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
PIN = "829d1847c18d77f40501fe4d988eec6e7867c94d"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--rules", action="store_true", help="Build the rule-stage probe")
    args = parser.parse_args()
    source, output = args.source.resolve(), args.output.resolve()
    git = ["git", "-C", str(source)]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != PIN:
        parser.error("Unexpected native revision")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"], text=True).strip():
        parser.error("Modified native source")
    if output.exists():
        parser.error("Output already exists")
    with tempfile.TemporaryDirectory(prefix="temporal-multi-probe-") as temporary:
        copy = Path(temporary) / "source"
        subprocess.run(["git", "clone", "--quiet", "--no-hardlinks", str(source), str(copy)], check=True)
        subprocess.run(["git", "-C", str(copy), "checkout", "--quiet", "--detach", PIN], check=True)
        (copy / "src/automata.mli").unlink()
        target = "rules_probe" if args.rules else "native_multi_probe"
        source_file = "RulesProbe.ml" if args.rules else "NativeMultiProbe.ml"
        shutil.copy2(HERE / source_file, copy / f"src/{target}.ml")
        subprocess.run(["ocamlbuild", "-use-ocamlfind", "-r", f"src/{target}.native"],
                       cwd=copy, check=True)
        with output.open("xb") as stream, (copy / f"_build/src/{target}.native").open("rb") as binary:
            shutil.copyfileobj(binary, stream)
        output.chmod(0o755)


if __name__ == "__main__":
    main()
