# Temporal representation scaling

The baseline uses the ordinary occurrence-based frontend. The shared mode
uses one formula with `sharedGuardCheckAt_correct`, preserving the same
source safety contract. The suite includes repeated guards, nested previous,
a nonconstant two-field update and a star. Each mode checks its expected
verdict. The optimized interface requires the caller to supply a fixed guard.

The [final CPU 4 run](cpu4-final/observations.csv) and
[repeat](cpu4-final-repeat/observations.csv) record monitor width,
generated syntax node count, syntax traversal time, checking time and
process peak RSS. Each is a single observation per case and mode. The
syntax traversal is measured separately from the public check, which
compiles again. RSS covers the complete process and includes runtime
overhead. Reachable monitor states were not measured. No KATch comparison
is applicable to these representation experiments.

For example, the nested case uses width 32 in the baseline and 8 in
shared mode. The previous case uses width 128 and 4 respectively.
The smaller widths are structural counts of possible encodings, not
counts of reachable states. These results do not establish scaling for
arbitrary formulas or automatic deduplication.

```sh
(cd lean && lake build netkat-temporal-scaling-bench)
python3 benchmarks/temporal-scaling/run.py /tmp/temporal-scaling-new
python3 benchmarks/temporal-scaling/audit.py
```

The runner uses the default process stack, CPU 4 and no time limit.
The earlier six-case runs are preserved with their source snapshots in
`source-v1`. The audit checks saved evidence and source hashes. It does
not rerun the checker or verify binary reproducibility.
