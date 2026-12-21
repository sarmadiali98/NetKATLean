"""Build separate native variants and probes from a clean pinned checkout."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ADVERSARIAL = HERE.parent / "temporal-adversarial"
PIN = "829d1847c18d77f40501fe4d988eec6e7867c94d"


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    git = ["git", "-C", str(args.source.resolve())]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != PIN:
        parser.error("Unexpected revision")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=all"], text=True).strip():
        parser.error("Source must be clean")
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    hashes = {}
    with tempfile.TemporaryDirectory(prefix="temporal-review-build-") as tmp:
        for variant in ("upstream", "two_changes", "coverage"):
            source = Path(tmp) / variant
            subprocess.run(["git", "clone", "--quiet", "--no-hardlinks", str(args.source.resolve()), str(source)], check=True)
            patch = {"two_changes": ADVERSARIAL / "experimental-cpu4/pruning-and-rules.patch",
                     "coverage": HERE / "coverage-experiment.patch"}.get(variant)
            if patch:
                subprocess.run(["git", "-C", str(source), "apply", "--unidiff-zero", str(patch)], check=True)
            # Expose interfaces in this disposable copy only.
            (source / "src/automata.mli").unlink()
            for src, dst in (("NativeMultiProbe.ml", "native_multi_probe.ml"),
                             ("RulesProbe.ml", "rules_probe.ml")):
                shutil.copy2(ADVERSARIAL / src, source / "src" / dst)
            subprocess.run(["ocamlbuild", "-use-ocamlfind", "-r", "src/tkat.native",
                            "src/native_multi_probe.native", "src/rules_probe.native"],
                           cwd=source, check=True, stdout=subprocess.DEVNULL)
            directory = out / variant
            directory.mkdir()
            for name in ("tkat", "native_multi_probe", "rules_probe"):
                target = directory / name
                shutil.copy2(source / f"_build/src/{name}.native", target)
                hashes[f"{variant}/{name}"] = sha(target)
            if variant == "coverage":
                (source / "src/fdd.mli").unlink()
                shutil.copy2(HERE / "CoverageTest.ml", source / "src/coverage_test.ml")
                subprocess.run(["ocamlbuild", "-no-hygiene", "-build-dir", "_coverage_build",
                                "-use-ocamlfind", "-r", "src/coverage_test.native"], cwd=source,
                               check=True, stdout=subprocess.DEVNULL)
                subprocess.run(["taskset", "-c", "4", "_coverage_build/src/coverage_test.native"],
                               cwd=source, check=True)
    (out / "hashes.json").write_text(json.dumps(hashes, indent=2) + "\n")


if __name__ == "__main__":
    main()
