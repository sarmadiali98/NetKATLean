# Per-partition intersection memo

The experiment used a fresh 16-slot, direct-mapped memo per snapshot
partition. It reused the composition memo's fingerprint and exact
operand equality checks. Lean proved the memoized traversal returns
the same obligations as the covered-partition traversal for every
memo state. `Full.regionCheck_eq_check` and the full-history tests passed.

| Case | Covered baseline (ms) | Intersection memo (ms) | Change |
|---|---:|---:|---:|
| `fuzz100k-144` | 8.805 | 3.863 | −56.1% |
| `fuzz100k-199` | 2.760 | 2.544 | −7.8% |
| `fuzz100k-209` | 6.447 | 5.063 | −21.5% |
| `fuzz100k-214` | 13.263 | 15.730 | +18.6% |

Ten of 14 cases improved and the median reduction was 1.2%. The
`fuzz100k-214` regression kept this version out of the active checker.
The replay does not isolate cache collisions, lookup overhead, or
retaining diagrams as causes.

The replay used the saved covered-partition executable, the same
14 locked inputs, and a persistent warmed KATch JVM on CPU 4. It
used 150 warmup calls per case, seven samples per case and engine,
and no timeout. The audit verified all 490 timed verdicts.

[Experiment patch](results/cpu4-intersection-memo/experiment.patch) ·
[Summary](results/cpu4-intersection-memo/summary.csv) ·
[Observations](results/cpu4-intersection-memo/observations.csv) ·
[Manifest](results/cpu4-intersection-memo/manifest.json)

## Confirmation and decision

The full 14-case repeat used both original executable hashes on CPU 4,
the same pinned KATch revision and JAR, 150 warmup calls per case, seven
samples per engine and case, and no timeout. All 490 verdicts matched.

| Case | Covered baseline (ms) | Intersection memo (ms) | Change |
|---|---:|---:|---:|
| `fuzz100k-144` | 9.084 | 3.886 | −57.2% |
| `fuzz100k-209` | 6.668 | 4.986 | −25.2% |
| `fuzz100k-214` | 13.490 | 11.534 | −14.5% |
| `matrix-16-missing` | 5.788 | 5.996 | +3.6% |

Thirteen of 14 case medians improved and the median reduction was
6.6%. The original `fuzz100k-214` slowdown did not reproduce. The only
slower median was `matrix-16-missing`. In seven additional CPU 4
batches of seven fresh processes per build with alternating order,
it was faster in six batches and 1.4% faster at the median paired ratio.
All 98 targeted verdicts matched.

The memo was retained based on the full-suite gains and the absence
of a repeatable slowdown in the follow-up timings.

[Repeat summary](results/cpu4-intersection-memo/confirmation/summary.csv) ·
[Repeat observations](results/cpu4-intersection-memo/confirmation/observations.csv) ·
[Repeat manifest](results/cpu4-intersection-memo/confirmation/manifest.json) ·
[Matrix timing follow-up](results/cpu4-intersection-memo/confirmation/matrix-16-missing-fresh.csv)
