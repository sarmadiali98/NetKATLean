# Covered snapshot partition shortcut

When the intersection is structurally equal to the incoming region,
the partitioner keeps that region and takes the matching branch without
computing a difference. Lean verifies the decoded partition through
`mem_regions` and preserves `Full.regionCheck_eq_check`.

The paired run compared against the disjoint-only executable, rebuilt
byte-for-byte from that version. It used the locked 14 cases on CPU 4,
150 warmup calls per case in one persistent KATch JVM, seven samples per
case and engine, and no timeout. The audit verified all 490 verdicts.

| Case | Disjoint only (ms) | Covered shortcut (ms) | Change |
|---|---:|---:|---:|
| `fuzz100k-144` | 9.602 | 8.889 | −7.4% |
| `fuzz100k-199` | 3.089 | 2.804 | −9.2% |
| `fuzz100k-209` | 6.563 | 6.784 | +3.4% |
| `fuzz100k-214` | 14.519 | 13.413 | −7.6% |

Twelve of 14 case medians improved. The median case reduction was 2.3%.
Warmed KATch had the lower median on 12 of 14 cases.

[Summary](results/cpu4-covered-partition/summary.csv) ·
[Observations](results/cpu4-covered-partition/observations.csv) ·
[Manifest](results/cpu4-covered-partition/manifest.json)
