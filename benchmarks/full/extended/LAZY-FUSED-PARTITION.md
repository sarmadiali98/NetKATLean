# Lazy fused snapshot split

The experiment shared recursive visits to operand rows and output keys.
It built the matching diagram eagerly and deferred difference rows and
diagrams with thunks. The disjoint and covered checks ran before forcing
the difference. Lean certified both results through
`SPP.regionSplit_correct` and preserved `Full.regionCheck_eq_check`.

| Case | Covered baseline (ms) | Lazy fused (ms) | Change |
|---|---:|---:|---:|
| `fuzz100k-144` | 10.013 | 13.064 | +30.5% |
| `fuzz100k-199` | 2.952 | 3.020 | +2.3% |
| `fuzz100k-209` | 6.970 | 8.664 | +24.3% |
| `fuzz100k-214` | 13.341 | 13.998 | +4.9% |

Six of 14 case medians improved and the median rose by 0.8%. These
measurements include building and retaining the thunks. Covered-partition
remains the active checker.

The replay used the saved covered-partition binary and the 14 locked
inputs on CPU 4. One persistent KATch JVM received 150 warmup calls
per case, with seven samples per case and engine and no timeout.
All 490 timed verdicts matched. The full-history Lean regressions passed.

[Experiment patch](results/cpu4-lazy-fused-partition/experiment.patch) ·
[Summary](results/cpu4-lazy-fused-partition/summary.csv) ·
[Observations](results/cpu4-lazy-fused-partition/observations.csv) ·
[Manifest](results/cpu4-lazy-fused-partition/manifest.json)
