# StacKAT comparison

Run `taskset -c 4 python3 benchmarks/stackat/compare.py` after building
`NetKATLean.StacKAT` in the `lean` workspace. Node.js and network access are
required. The script downloads the [PLDI artifact](https://zenodo.org/records/15464342)
and checks its SHA-256 before executing its decision functions in Node.

The eight stack-free cases compare the certified NetKAT reduction with the
artifact. Three stack cases compare the artifact with individually proved
Lean laws. The Lean stack-free value domain is `Fin 2`. The chosen cases
avoid dependence on the artifact's additional unspecified field values.

[Results](results.csv) record verdict agreement only. This is a small
correctness smoke test. It supplies no timing comparison or evidence for
general stack equivalence. The full StacKAT decision procedure is open.
The separate [scoped-save fragment](../stackat-scoped/README.md) also
supports proved, well-bracketed field saves and restores.

## Native timing comparison

The [timing corpus](timing_cases.py) contains 14 stack-free pairs. The
compiled Lean checker uses `Local.check` over one field and three values.
The third value represents an unmentioned field value in these cases.
The native engine runs the pinned artifact's unmodified `decideLGE`.
The runner checks each verdict against the declared answer and the other
engine. It does not time the individual Lean stack-law proofs as a general
stack checker.

```sh
(cd lean && lake build stackat-bench)
python3 benchmarks/stackat/generate_timing.py --check
python3 benchmarks/stackat/run_timing.py output/stackat-lean-first --cpu 4
python3 benchmarks/stackat/run_timing.py output/stackat-native-first --cpu 4 --native-first
```

Use `--artifact /path/to/stackatv1.html` for an offline run with the pinned
SHA-256. The engines run sequentially on the same logical CPU. Each case
gets 20 warmups and 15 measured checks. Parsing and process startup are
excluded. Native parse time is recorded separately and native AST interning
persists across cases. The native procedure also computes ordering and
witness information, while Lean returns a Boolean. These differences limit
interpretation of speed ratios. No native stack equivalence or KATch timing
claim follows from this experiment.

The [Lean-first](results-native-lean-first/summary.csv) and
[native-first](results-native-node-first/summary.csv) runs contain raw
observations and provenance. All 420 paired observations agreed.

## Three-way stack-free comparison

The initial 14 pairs and 30 deterministic held-out pairs compare the
certified Lean checker, the PLDI artifact's native decision procedure and
Cornell KATch. The held-out generator uses seed 20261220. Both suites use one
field and three values. The independent finite relational oracle is in
`heldout_cases.py`. The native and KATch operands are both guarded to the
same three values. The Lean theorem
`StacKAT.Local.guardedInt_check_correct` establishes the corresponding
integer-domain guard property. The translation to KATch is an adapter
validated by the finite corpus, with no separate Lean proof of the Scala
parser or external implementations.

| Suite | Pairs | Matched observations | Evidence |
|---|---:|---:|---|
| Initial | 14 | 210 | [summary](results-three-way/summary.csv) |
| Held out | 30 | 450 | [summary](results-heldout-three-way/summary.csv) |

Each observation contains a verdict and checker time from all three engines.
The engines run sequentially on CPU 4, with 64 warmups per case and 15
measurements. KATch runs in one warmed JVM and clears its caches per iteration.
Parsing is excluded. Native StacKAT retains its AST interning across cases
and computes ordering and witnesses. Lean and KATch return Boolean verdicts.
The very small, single-field workloads and different runtime overheads limit
performance conclusions. These runs provide no general stack-equivalence
or native stack-performance result.

To audit the saved inputs, oracle verdicts, counts and medians offline:

```sh
python3 benchmarks/stackat/audit.py
python3 benchmarks/stackat/audit.py --check-sources
```

The second command additionally checks the recorded source hashes against
the current checkout. A later source change may require a new run to make a
current performance claim.

To reproduce, build the pinned KATch checkout with the adapter using Java
and sbt. Set `ROOT` to this repository's absolute path and `KATCH` to a
separate checkout directory.

```sh
ROOT="$(pwd)"
KATCH=/path/to/cornell-katch
git clone https://github.com/cornell-netlab/KATch.git "$KATCH"
git -C "$KATCH" checkout --detach c47e7419c5b78f48361faeeaadfbe56b430eb224
(cd "$KATCH" && sbt -batch "set Compile / unmanagedSources += file(\"$ROOT/benchmarks/stackat/StacKATKatchBenchmark.scala\")" assembly)
(cd lean && lake build stackat-bench stackat-heldout-bench)
JAR="$KATCH/target/scala-3.3.1/KATch-assembly-0.1.0-SNAPSHOT.jar"
python3 benchmarks/stackat/run_katch.py output/stackat-three-way --katch-source "$KATCH" --jar "$JAR" --cpu 4
python3 benchmarks/stackat/run_katch.py output/stackat-heldout --suite held-out --katch-source "$KATCH" --jar "$JAR" --cpu 4
```

Node.js, Python 3, taskset and access to the pinned PLDI HTML are required.
For offline use, pass `--artifact /path/to/stackatv1.html`. The runner checks
its SHA-256. Output directories must be new. The manifests record source and
binary hashes, commands and protocol. Checkers have no time limit.
