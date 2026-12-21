# Stable indices for matrix closure selection

All six matrix case medians improved against the saved extended baseline.
The median reduction across the matrix cases was 16.6%. Across all 14
cases, 11 improved and the median reduction was 3.0%. The largest
observed slowdown was 2.3% on `fuzz100k-144`. Warmed KATch still had
the lower median on all 14.

| Case | Saved baseline (ms) | Indexed selector (ms) | Warmed KATch (ms) | Change vs baseline |
|---|---:|---:|---:|---:|
| `matrix-4-reorder` | 0.594 | 0.535 | 0.196 | −10.0% |
| `matrix-4-missing` | 0.490 | 0.440 | 0.106 | −10.2% |
| `matrix-8-reorder` | 1.686 | 1.418 | 0.297 | −15.9% |
| `matrix-8-missing` | 1.449 | 1.197 | 0.248 | −17.3% |
| `matrix-16-reorder` | 8.176 | 6.737 | 0.938 | −17.6% |
| `matrix-16-missing` | 7.827 | 5.733 | 1.217 | −26.8% |
| `fuzz100k-214` | 16.494 | 16.500 | 7.853 | +0.03% |

The new selector first checks for a silent self-loop as before. When a
loop exists, it assigns each control the index of its first row in the
shared adjacency list. The compiled adjacency uses those natural
numbers for equality and membership tests and reads successor rows
through an array. Row construction still uses exact structural
equality to assign indices.

Lean proves that the derivative support contains every silent target,
so each target has a row. `indexedAdjacencyClosed_eq` proves that indexing
preserves the two-step closure test, and `prefersIndexedSquaring_eq`
connects the executable selector to the original structural rule.
`Full.regionCheck_eq_check` keeps its existing statement.

The paired replay used the saved extended-baseline executable, the
same pinned KATch revision and JAR, and all 14 locked inputs. Both
Lean builds and KATch ran sequentially on CPU 4. One persistent JVM
received 150 warmup calls per case. The runner recorded seven samples
per engine and case with no timeout. The audit verified all 490
verdicts, all 70 medians, input hashes, and the six matrix pairs.

To reproduce, build the new `netkat-full-bench` in `lean/` and provide a
separate build of the pre-index extended benchmark executable.

```sh
python3 benchmarks/full/extended/run_extended.py /path/to/KATch /path/to/new-results \
  --cpu 4 --baseline-regions /path/to/saved-baseline
python3 benchmarks/full/extended/audit.py /path/to/new-results \
  --binary lean/.lake/build/bin/netkat-full-bench
```

[Summary](results/cpu4-control-indices/summary.csv) ·
[Observations](results/cpu4-control-indices/observations.csv) ·
[Manifest](results/cpu4-control-indices/manifest.json) ·
[Selected paths](results/cpu4-control-indices/paths.csv)

## Confirmation replay

The repeat used identical executable hashes, input hashes, KATch revision,
and JAR. Both Lean builds and warmed KATch ran sequentially on CPU 4,
with 150 warmup calls per case, seven samples per case and engine, and
no timeout. The audit verified all 490 verdicts, all 70 medians, and the
six matrix pairs.

| Case | First reduction | Repeat reduction | Repeat baseline (ms) | Repeat indexed (ms) |
|---|---:|---:|---:|---:|
| `matrix-4-reorder` | 10.0% | 7.2% | 0.588 | 0.546 |
| `matrix-4-missing` | 10.2% | 2.3% | 0.489 | 0.478 |
| `matrix-8-reorder` | 15.9% | 14.7% | 1.689 | 1.441 |
| `matrix-8-missing` | 17.3% | 19.9% | 1.494 | 1.196 |
| `matrix-16-reorder` | 17.6% | 21.2% | 8.386 | 6.610 |
| `matrix-16-missing` | 26.8% | 19.4% | 7.400 | 5.966 |

The matrix median reduction was 17.0% on repeat, compared with 16.6%
in the first run. All six matrix changes stayed positive, including
both 16-value gains. The 4-value missing-write gain was smaller on
repeat. Across all 14 cases, 10 improved in the repeat and the median
reduction was 2.9%. The largest observed slowdown was 3.3% on
`fuzz100k-214`. Warmed KATch had the lower median on all 14 cases.

[Repeat summary](results/cpu4-control-indices/confirmation/summary.csv) ·
[Repeat raw observations](results/cpu4-control-indices/confirmation/observations.csv) ·
[Repeat run manifest](results/cpu4-control-indices/confirmation/manifest.json) ·
[Repeat paths](results/cpu4-control-indices/confirmation/paths.csv)

## Promotion review

Keep the indexed selector in the full-history checker. All six matrix
fixtures improved in both paired CPU 4 runs. Both 16-value fixtures
saved more than 1.4 ms per check in each run. The median for the eight
frontier fixtures was effectively flat, and the 3.3% slowdown seen on
`fuzz100k-214` in the repeat was 0.03% in the first run. Warmed KATch
remained faster throughout the corpus.

The additional code assigns indices only during closure selection
after the self-loop check. The Lean proof covers control-index
equality, adjacency lookup, and the complete two-step closure test.
The matrix and frontier implementations continue to use their existing
correctness theorems. Keep the saved executable as the comparison
baseline for future matrix work.

Full local release verification passed for all three packages and
consumers, 15 Lean integration files, 35 Python tests, and package
independence. The release executable matched the two reviewed runs.
Its separate paired CPU 4 replay passed all 490 verdicts and preserved
all six matrix selections. All six matrix medians improved again,
with a 14.9% median reduction. The two 16-value reductions were
21.6% and 18.5%. The eight frontier cases had a 0.9% median slowdown.
The frozen dup-free audit passed.

[Release replay summary](results/cpu4-control-indices/release-verification/summary.csv) ·
[Release observations](results/cpu4-control-indices/release-verification/observations.csv) ·
[Release run manifest](results/cpu4-control-indices/release-verification/manifest.json)
