"""Run a current Lean and pinned native DyNetiKAT subset on CPU 4."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
from v11_campaign import queries, native_records, reference_records, FIXED


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("cache", type=Path)
    p.add_argument("inputs", type=Path)
    p.add_argument("output", type=Path)
    args = p.parse_args()
    cache = args.cache.resolve()
    source, = (cache / "sources").glob("DyNetiKAT-1c6bd422*")
    lock = json.loads((HERE / "lock.json").read_text())
    for name, digest in lock["source_files"].items():
        if sha(source / name) != digest:
            raise ValueError(f"Native source differs from pinned archive: {name}")
    binary = ROOT / "lean/.lake/build/bin/dynet-evaluation-bench"
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    names = [*FIXED, *(f"fattree_6_pods_{g}.json" for g in
                       ("reachability_1", "reachability_2", "waypointing", "all_properties"))]
    env = dict(os.environ, PYTHONDONTWRITEBYTECODE="1", PYTHONHASHSEED="0",
               MAUDE_LIB=str(cache / "maude/usr/share/maude"),
               LD_LIBRARY_PATH=str(cache / "maude/usr/lib/x86_64-linux-gnu"))
    results = []
    for name in names:
        origin = (source / "benchmarks" / name if name in FIXED else
                  args.inputs / name)
        folder = out / name.removesuffix(".json")
        folder.mkdir()
        path = folder / name
        if not origin.is_file():
            origin = args.inputs / name.removesuffix(".json") / name
        if sha(origin) != lock["inputs"][name]:
            raise ValueError(f"Input differs from lock: {name}")
        shutil.copy2(origin, path)
        expected = list(queries(path))
        leanlog = folder / "lean.jsonl"
        with leanlog.open("w") as stdout, (folder / "lean.stderr").open("w") as stderr:
            proc = subprocess.run(["taskset", "-c", "4", binary, path], stdout=stdout, stderr=stderr)
        if proc.returncode not in (0, 1):
            raise ValueError("Lean execution failed")
        lean = native_records(leanlog, expected)
        with tempfile.TemporaryDirectory(prefix="dynet-eval-") as tmp:
            work = Path(tmp) / "source"
            shutil.copytree(source, work, ignore=shutil.ignore_patterns("output", "__pycache__"))
            reflog = folder / "reference.stdout"
            with reflog.open("w") as stdout, (folder / "reference.stderr").open("w") as stderr:
                proc = subprocess.run(["taskset", "-c", "4", sys.executable, HERE / "reference.py",
                    work, cache / "maude/usr/bin/maude", cache / "bin/katbv", "raw", path],
                    cwd=work, env=env, stdout=stdout, stderr=stderr)
            reference = reference_records(reflog, expected, proc.returncode)
        for l, r in zip(lean, reference, strict=True):
            results.append(dict(input=name, packet=r["packet"], index=r["index"],
                lean=l["verdict"], reference=r["reference_verdict"],
                reference_status=r["reference_status"], diagnostic=l["diagnostic"],
                reference_exit=proc.returncode))
        (folder / "hashes.json").write_text(json.dumps({f.name: sha(f) for f in folder.iterdir()
            if f.is_file()}, indent=2) + "\n")
        print(name, flush=True)
    (out / "results.json").write_text(json.dumps(results, indent=2) + "\n")
    manifest = dict(cpu=4, source_revision="1c6bd422377853378c7516a7875009fcfb5ba881",
                    backend="netkat-idd", lean_sha256=sha(binary),
                    adapter_sha256=sha(HERE / "reference.py"), runner_sha256=sha(Path(__file__)),
                    maude_sha256=sha(cache / "maude/usr/bin/maude"),
                    katbv_sha256=sha(cache / "bin/katbv"), queries=len(results),
                    matches=sum(r["lean"] == r["reference"] and r["reference"] is not None for r in results),
                    mismatches=sum(r["lean"] != r["reference"] and r["reference"] is not None for r in results),
                    nonverdicts=sum(r["lean"] is None or r["reference"] is None for r in results))
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(manifest)
    if manifest["mismatches"] or manifest["nonverdicts"]:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
