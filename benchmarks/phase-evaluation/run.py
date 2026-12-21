"""Run the separate phase probes on CPU 4 without checker timeouts."""
import argparse
import csv
import hashlib
import io
import json
import os
from pathlib import Path
import platform
import subprocess
import sys
import time

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "benchmarks/stackat-scoped"))
from cases import cases, expected
from generate import native

ARTIFACT_SHA = "8b1b64e088b799d6bcca4191687e06c988c4c0afa295334c08b18bf873ee34be"
KATCH_PIN = "c47e7419c5b78f48361faeeaadfbe56b430eb224"


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("output", type=Path)
    p.add_argument("--artifact", type=Path, required=True)
    p.add_argument("--katch-jar", type=Path, required=True)
    p.add_argument("--katch-source", type=Path, required=True)
    args = p.parse_args()
    os.sched_setaffinity(0, {4})
    git = ["git", "-C", str(args.katch_source.resolve())]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != KATCH_PIN:
        p.error("Unexpected KATch revision")
    if subprocess.check_output(git + ["status", "--porcelain", "--untracked-files=no"], text=True).strip():
        p.error("KATch tracked source is modified")
    if sha(args.artifact) != ARTIFACT_SHA:
        p.error("Unexpected StacKAT artifact")
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    prefix = ["taskset", "-c", "4"]
    lean = ROOT / "lean/.lake/build/bin/phase-evaluation-bench"
    (out / "lean.csv").write_text(subprocess.check_output(prefix + [str(lean), "1", "3"], text=True))
    guard = "((f==0)+(f==1)+(f==2))"
    rendered, render_times = [], []
    for name, a, b in cases():
        start = time.perf_counter_ns()
        left, right = f"{guard} ({native(a)})", f"{guard} ({native(b)})"
        render_times.append(dict(case=name, render_ns=time.perf_counter_ns() - start))
        rendered.append([name, left, right])
    request = dict(cases=rendered, warmup=1, samples=3)
    (out / "native-inputs.json").write_text(json.dumps(request, indent=2) + "\n")
    (out / "render.json").write_text(json.dumps(render_times, indent=2) + "\n")
    native_out = subprocess.check_output(prefix + ["node", str(HERE / "native_phases.js"),
        str(args.artifact.resolve())], input=json.dumps(request), text=True)
    (out / "native.json").write_text(native_out + "\n")
    old = ROOT / "benchmarks/stackat/results-three-way"
    manifest = json.loads((old / "manifest.json").read_text())
    if manifest["katch_revision"] != KATCH_PIN or sha(old / "inputs.tsv") != manifest["inputs_sha256"]:
        raise ValueError("Stack-free input lock mismatch")
    (out / "katch-inputs.tsv").write_bytes((old / "inputs.tsv").read_bytes())
    cmd = prefix + ["java", "-Xms256m", "-Xmx4g", "-Xss10m", "-XX:ActiveProcessorCount=1",
                    "-cp", str(args.katch_jar.resolve()), "nkpl.StacKATPhases",
                    str(out / "katch-inputs.tsv"), "1", "3"]
    (out / "katch.csv").write_text(subprocess.check_output(cmd, text=True))
    sources = [HERE / n for n in ("run.py", "generate.py", "audit.py", "native_phases.js", "StacKATPhases.scala")]
    sources += [ROOT / "lean/DyNetKAT/BenchmarkPhaseEvaluation.lean",
                ROOT / "benchmarks/stackat-scoped/cases.py",
                ROOT / "benchmarks/stackat-scoped/generate.py",
                ROOT / "benchmarks/stackat/timing_cases.py"]
    for package in ("NetKATLean", "KATLean"):
        sources += sorted((ROOT / "packages" / package / package).rglob("*.lean"))
    (out / "manifest.json").write_text(json.dumps(dict(cpu=4, warmup=1, samples=3,
        platform=platform.platform(), katch_revision=KATCH_PIN, artifact_sha256=ARTIFACT_SHA,
        katch_jar_sha256=sha(args.katch_jar), lean_sha256=sha(lean),
        sources={str(f.relative_to(ROOT)): sha(f) for f in sources},
        files={f.name: sha(f) for f in out.iterdir()}, scoped_expected=expected(),
        limitations="Separate scoped and stack-free suites. Instrumented native witness time is "
                    "shortest-path search and construction. No checker timeout."), indent=2) + "\n")
    subprocess.run([sys.executable, "-B", str(HERE / "audit.py"), str(out)], check=True)


if __name__ == "__main__":
    main()
