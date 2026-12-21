# Evaluation comparisons

## Historical checker-only ratios

Each ratio is the geometric mean of per-case native or KATch median divided by the Lean median.
Ratios above one favor Lean for the measured interval. These are descriptive, unequal-work comparisons.

| Suite | Cases | Native / Lean | KATch / Lean |
|---|---:|---:|---:|
| Stack-free initial | 14 | 1184.87x | 33.79x |
| Stack-free held out | 30 | 848.87x | 12.63x |
| Scoped, Lean first | 12 | 618.30x | N/A |
| Scoped, native first | 12 | 662.09x | N/A |

Stack-free runs use 15 samples and 64 warmups. Scoped runs use 7 samples and 8 warmups.
Native StacKAT constructs ordering witnesses. Lean and KATch return Boolean results.
Native AST interning persists. KATch clears caches before parsing.
Scoped saves have no KATch encoding in this comparison. No general stack result follows.

## Fresh phase probe

CPU 4, one warmup and three samples. Per-case phase medians are in [phases.csv](phases.csv).
These instrumented runs diagnose cost placement and do not replace the historical timing runs.
The native scoped probe and Lean scoped probe measure different work. Temporal cases are Lean-only.
KATch uses the stack-free corpus, which differs from the scoped corpus.

## Temporal native comparisons

The [single-field](../../temporal-native/README.md) and [two-field](../../temporal-multifield/README.md)
ledgers compare Lean checking with native compilation including process startup.
They do not establish speedups. Native rule interpretation and Lean checking answer a restricted
singleton-ingress success question. Native compilation and Lean checking are separate tasks.
Use the [Temporal scaling](../../temporal-scaling/README.md) ledger for syntax traversal and checking,
with the caveat that the public check compiles again. The new probe stages the actual Lean pipeline.
