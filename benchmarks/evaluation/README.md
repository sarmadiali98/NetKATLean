# Final evaluation

The [snapshot](e1/snapshot.json) records the working revision and source
hashes, including local changes. The full and extended runs reuse their
historical workloads. The separate [network corpus](network.py) contains
four independently constructed topologies, each with a reordered and a
history-erased comparison. The [lock](network-lock.json) binds inputs and
expected verdicts before execution. These are synthetic networks.

All runs use CPU 4 without checker deadlines. Full-history runs use
150 warmups per case in one KATch JVM and seven samples per engine.
The dup-free replay follows the separate frozen protocol and pinned KATch
revision. The original frozen artifact remains unchanged.

```sh
python3 -B benchmarks/evaluation/audit.py
python3 -B benchmarks/evaluation/report.py
python3 benchmarks/dup-free/audit_frozen.py benchmarks/evaluation/e1/dup-free-current
```

For a new run, build `netkat-full-bench` and `netkat-spp-bench` in
`lean`, then follow the [full](../full/README.md),
[extended](../full/extended/README.md) and
[dup-free](../dup-free/FROZEN.md) reproduction instructions with fresh output
directories. Run `network.py KATCH_CHECKOUT NEW_OUTPUT --cpu 4` for the
additional network cases. Times are checker medians and exclude parsing.

## Results

The region checker to KATch ratio of case medians has geometric mean
0.76x on the original 20 cases, 3.16x on the extended 14 and 1.60x on
the eight new network queries. Region checking was faster on 11, 1 and
2 cases respectively. Ratios below one favor Lean. These suites are
reported separately and are not pooled into a headline score.

The dup-free replay passed the frozen audit with 2,616 measurements and
1,600 warmups. Adaptive Lean had the lower median on 270 of 384 cases.
The geometric mean Lean/KATch ratio was 0.137x. This is a new local
replay and leaves the original frozen evidence intact.

Raw observations, per-case medians, input files and environment manifests
are under [e1](e1/). The snapshot records source hashes and the Git base
revision, including uncommitted source. It is not a published release.

The authoritative dup-free result is [dup-free-current](e1/dup-free-current/summary.csv).
The earlier `dup-free` directory used a stale executable and is retained
for provenance. Its timing results are superseded by the rebuilt run.
