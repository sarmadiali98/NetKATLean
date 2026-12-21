# Fused snapshot intersection and subtraction

The experiment walked the input rows and their supported output keys
once. Each recursive call returned certified matching and remaining
children, and the two diagrams were assembled from the returned rows.
Lean proved both results in `SPP.regionSplit_correct` and preserved
`Full.regionCheck_eq_check`. The full-history Lean regressions passed.

| Case | Covered baseline (ms) | Fused (ms) | Change |
|---|---:|---:|---:|
| `fuzz100k-144` | 8.707 | 10.492 | +20.5% |
| `fuzz100k-199` | 2.771 | 2.882 | +4.0% |
| `fuzz100k-209` | 6.236 | 6.635 | +6.4% |
| `fuzz100k-214` | 12.861 | 13.494 | +4.9% |

Five of 14 case medians improved and the median rose by 0.4%. This
implementation assembles both outputs even when the covered baseline
can stop after finding an empty or unchanged intersection. The replay
measures the combined effect of fused traversal and that eager output
construction. Covered-partition remains the active checker.

The paired replay used the saved covered-partition executable and all
14 locked inputs on CPU 4. One persistent KATch JVM received 150 warmup
calls per case. The runner recorded seven samples per case and engine
with no timeout. The audit verified all 490 verdicts and 70 medians.

[Experiment patch](results/cpu4-fused-partition/experiment.patch) ·
[Summary](results/cpu4-fused-partition/summary.csv) ·
[Observations](results/cpu4-fused-partition/observations.csv) ·
[Manifest](results/cpu4-fused-partition/manifest.json)
