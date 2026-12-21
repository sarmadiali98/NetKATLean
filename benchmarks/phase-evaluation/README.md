# Evaluation phase accounting

The [CPU 4 evidence](cpu4/report.md) separates the historical comparison
ratios from a fresh diagnostic run. [Per-case medians](cpu4/phases.csv)
are derived from the raw observations in `cpu4/`.

## Measurement boundaries

- Lean scoped StacKAT starts with constructed syntax. `guard_ns` measures
  scope erasure, including finite value tests. `compile_ns` translates the
  erased policies to NetKAT. `direction_ns` selects the checking direction.
  `check_ns` runs the selected Boolean checker.
- Lean Temporal starts with constructed source policies. Guard collection
  and numbering precede monitor bundling and program compilation.
  `check_ns` runs the region checker on the compiled program. The direction
  column is zero because no separate direction stage is measured. The
  staged expressions have reflexivity proofs against the public definitions,
  and the probe also checks the Temporal public verdict outside the timed
  interval.
- Native StacKAT parses guarded text. The Python `render.json` observations
  measure adapter rendering, not execution of guards. Native guard execution
  is included in automaton construction. Instrumentation times native
  `minaut` and `shortestDifferingPath` calls inside the original decision
  function. Witness time includes path search and construction. Remaining
  decision work is reported as `other_ns`. Instrumentation adds overhead.
  Native interning persists across iterations.
- KATch runs only the guarded stack-free inputs. Cache clearing, parsing
  and Boolean checking have separate timers in the warmed JVM. Guard
  execution is part of checking. This adapter does not encode stack saves.
- Temporal native compilation observations in the existing native suites
  include compiler process startup. They cannot be divided by Lean checking
  time to infer speedups. The new Lean phase probe uses four separate
  Temporal workloads, and is not a paired native comparison.

The new run uses one warmup and three samples on CPU 4. It is diagnostic
and has no timeout. The historical stack-free and scoped campaigns have
their own repetition counts and engine order. Neither set equates native
witness construction with Boolean checking. The small domains and
restricted fragments limit generalization. No general stack-equivalence
or Temporal speedup claim follows.

## Audit and reproduce

```sh
python3 -B benchmarks/phase-evaluation/generate.py --check
python3 -B benchmarks/phase-evaluation/audit.py
python3 -B benchmarks/phase-evaluation/report.py --check
(cd lean && lake build phase-evaluation-bench)
```

Build the pinned KATch checkout and obtain the pinned StacKAT HTML as
described in the [stack-free comparison](../stackat/README.md). Set
`ROOT` to this repository and `KATCH` to that clean checkout at
`c47e7419c5b78f48361faeeaadfbe56b430eb224`. Set `JAR` to a new
absolute output path and `HTML` to the downloaded artifact.

```sh
(cd "$KATCH" && sbt -batch \
  "set Compile / unmanagedSources += file(\"$ROOT/benchmarks/phase-evaluation/StacKATPhases.scala\")" \
  "set assembly / assemblyOutputPath := file(\"$JAR\")" assembly)
python3 -B benchmarks/phase-evaluation/run.py /path/to/new-output \
  --artifact "$HTML" --katch-source "$KATCH" --katch-jar "$JAR"
python3 -B benchmarks/phase-evaluation/report.py /path/to/new-output
```

The runner requires Node.js, Java, Linux `taskset` and CPU 4. It checks
the source revision and artifact hash, records binary and source hashes,
and runs engines sequentially. The JAR hash records the supplied binary;
it does not prove that the binary was built from the recorded source.
The audit verifies saved files and verdicts without rerunning tools.
