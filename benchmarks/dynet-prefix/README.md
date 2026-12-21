# DyNetKAT packet-prefix comparison

This campaign checks two NetKAT prefixes with a common DyNetKAT continuation.
`PacketPrefixCheck.check_correct` proves the Boolean result equivalent to
strong bisimilarity of those processes for any shared continuation and
recursion environment. It uses the existing NetKAT SPP checker. It does not
decide equivalence of arbitrary communicating DyNetKAT processes.

The 12 cases cover two and three fields, three values, choice, sequencing,
and iteration. Both operands begin with a finite-domain guard. The
independent Python relation oracle checks that this guard preserves the
finite-schema semantics. KATch's Scala parser and the external checker are
outside the Lean proof. The guarded inputs are identical for both engines.

The [saved run](results-cpu4/summary.csv) uses CPU 4, 64 warmups and 15
measurements per case. Engines run sequentially, with a persistent warmed
KATch JVM and caches cleared before each parse. Parsing and process startup
are excluded from checker time. These results measure the shared NetKAT
prefix checker, including the guards, and provide no timing claim about
communication. Native DyNetiKAT measurements are separately documented in
[Campaign D](../../docs/DYNETIKAT_V11_CAMPAIGN_D.md).

```sh
python3 benchmarks/dynet-prefix/audit.py
python3 benchmarks/dynet-prefix/audit.py --check-sources
(cd lean && lake build dynet-prefix-bench)
```

Build Cornell KATch at `c47e7419c5b78f48361faeeaadfbe56b430eb224`
in a separate checkout. With `ROOT` set to the absolute repository path,
and `KATCH` set to that checkout, run

```sh
(cd "$KATCH" && sbt -batch "set Compile / unmanagedSources += file(\"$ROOT/benchmarks/dynet-prefix/DyNetPrefixKatch.scala\")" assembly)
JAR="$KATCH/target/scala-3.3.1/KATch-assembly-0.1.0-SNAPSHOT.jar"
python3 benchmarks/dynet-prefix/run.py output/dynet-prefix --katch-source "$KATCH" --jar "$JAR" --cpu 4
```

The runner requires Python 3, taskset and Java. It imposes no checker timeout.
The output directory must be new. Raw observations, guarded inputs, medians,
commands and hashes are recorded in the output directory.
