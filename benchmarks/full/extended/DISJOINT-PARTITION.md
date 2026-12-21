# Disjoint snapshot partition shortcut

The partitioner now reuses the incoming region when its intersection
with the current snapshot label is empty. The whole region belongs to
the rejecting branch, so it can skip the difference calculation.
Lean proves the revised partition agrees with the existing decoded
membership specification in `mem_regions`. The public
`Full.regionCheck_eq_check` theorem is unchanged.

| Case | Indexed baseline (ms) | Shortcut (ms) | Change |
|---|---:|---:|---:|
| `fuzz100k-144` | 14.241 | 9.294 | −34.7% |
| `fuzz100k-199` | 3.391 | 2.816 | −17.0% |
| `fuzz100k-209` | 8.842 | 6.609 | −25.3% |
| `fuzz100k-214` | 16.640 | 14.866 | −10.7% |
| `matrix-16-reorder` | 6.397 | 6.681 | +4.5% |

Thirteen of 14 case medians improved. The median case ratio was 5.5%
lower. KATch had the lower median on all 14 cases in this run.

The paired replay used the saved indexed-selector release verification
binary, CPU 4, a persistent KATch JVM with 150 warmup calls per case,
seven samples per engine and case, and no timeout. The pinned KATch
revision and JAR, locked input hashes, and expected verdicts matched
the baseline manifest. The audit verified all 490 timed verdicts,
all 70 medians, and the six matrix pairs. The full-history Lean
regressions passed.

[Summary](results/cpu4-disjoint-partition/summary.csv) ·
[Observations](results/cpu4-disjoint-partition/observations.csv) ·
[Manifest](results/cpu4-disjoint-partition/manifest.json)
