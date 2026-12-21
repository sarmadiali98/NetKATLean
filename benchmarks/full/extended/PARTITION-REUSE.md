# Reusing the intersection in snapshot subtraction

The experiment used the computed intersection as the right operand of
subtraction after the existing disjoint and covered checks. For an
incoming region R and label T, R minus (R intersect T) equals R minus T.
Lean verified the decoded partition, and `Full.regionCheck_eq_check`
and the full-history regressions passed.

Eight of 14 case medians improved and the median reduction was 1.8%.
On the main partition workloads, `fuzz100k-144` improved 2.7%,
`fuzz100k-209` slowed 1.3%, and `fuzz100k-214` slowed 10.8%
(14.168 to 15.697 ms). The checker retains the previous subtraction
operand.

All 490 verdicts matched in the CPU 4 replay against the saved
covered-partition build. It used the same pinned KATch revision and
JAR, a persistent JVM with 150 warmup calls per case, seven samples per
case and engine, and no timeout.

[Summary](results/cpu4-partition-reuse/summary.csv) ·
[Observations](results/cpu4-partition-reuse/observations.csv) ·
[Manifest](results/cpu4-partition-reuse/manifest.json)
