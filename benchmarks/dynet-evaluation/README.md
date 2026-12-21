# Current DyNetiKAT conformance subset

The [CPU 4 run](results-cpu4/manifest.json) compares the current Lean
v1.1 frontend and checker with a live, unmodified DyNetiKAT v1.1 source
snapshot using its native CLI and the netkat-idd backend. The adapter
redirects the generated backend file to the disposable source copy and
records phase spans. It leaves the native decision procedure in place.

| Input | Queries | Matching verdicts |
|---|---:|---:|
| Stateful firewall | 4 | 4 |
| Independent distributed controllers | 4 | 4 |
| Synchronized distributed controllers | 4 | 4 |
| Six-pod FatTree reachability 1 | 4 | 4 |
| Six-pod FatTree reachability 2 | 4 | 4 |
| Six-pod FatTree waypointing | 1 | 1 |
| Six-pod FatTree all properties | 9 | 9 |
| Total | 30 | 30 |

The native CLI reported 28 satisfied and two violated properties. The
violations are the two zero-reachability properties after updates in
the independent-controller input. Reachability verdicts in the ledger
are nonemptiness results, normalized using each property's =0 or !0
polarity. Waypoint verdicts are inclusion results. The two violations
are actual property failures, while a false nonemptiness verdict can
also be the expected safe outcome.

The firewall and controller cases exercise channel communication and
reconfiguration. These are bounded, specified observations of the
frontend's supported v1.1 fragment. Agreement is empirical and does
not establish equivalence of the native tool and Lean for arbitrary
DyNetKAT programs. The FatTree all-properties input repeats the
individual groups, so 30 is an observation count, not 30 independent
queries. The [common-continuation prefix suite](../dynet-prefix/README.md)
checks NetKAT prefixes, and [Campaign D](../dynetkat-native/README.md)
is historical performance evidence. Neither supplies the live results
above.

## Audit and replay

```sh
python3 -B benchmarks/dynet-evaluation/audit.py
(cd lean && lake build dynet-evaluation-bench)
```

The audit checks input hashes, raw observation hashes, query identities,
verdict normalization and the summary. It does not execute either
engine. Paths in logs are original provenance and need not exist.

For a live replay, provide a cache directory with the following layout.
The archive revision and all source file hashes are pinned in
[lock.json](lock.json). Extract the source archive under `sources/`.
Use the Maude installation and native netkat-idd binary from the
[Campaign D environment](../../docs/DYNETIKAT_V11_CAMPAIGN_D.md).
The recorded backend candidate revision is
`5822459fbfae0f0e9e0622843ebe30208f8bf189`; the exact executable
hashes are in the run manifest. Python needs the native tool's
dependencies, including NetworkX. Linux `taskset` and CPU 4 must be
available.

```text
CACHE/sources/DyNetiKAT-1c6bd422377853378c7516a7875009fcfb5ba881/
CACHE/maude/usr/bin/maude
CACHE/maude/usr/share/maude/
CACHE/maude/usr/lib/x86_64-linux-gnu/
CACHE/bin/katbv
```

```sh
python3 -B benchmarks/dynet-evaluation/run.py "$CACHE" \
  benchmarks/dynet-evaluation/results-cpu4 /path/to/new-results
python3 -B benchmarks/dynet-evaluation/audit.py /path/to/new-results
```

The output directory must be new. The runner accepts flat input files
or the saved per-case layout. It checks all pinned native source files
and input hashes, uses a fresh native source copy per input, runs both
engines sequentially on CPU 4 without a timeout, and fails on a
disagreement or missing verdict. The native source and tool binaries
are external prerequisites. The input files are included here.

The run records phase spans in stderr. It is a single conformance
pass, with no timing repetitions or JVM warmup protocol. Do not use
it to claim a speedup. Phase accounting and fair timing protocols
remain part of E3.
