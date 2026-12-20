# Per-check silent composition LRU experiment

The 16-entry memo made the median case 6.4% slower than keyed-visited.
Seven of 20 case medians improved. The geometric mean of the per-case
ratios was 1.19× keyed-visited. The largest loss was `dup-star-vs-12`
at 3.21×. The cycle without `dup` improved by 2.6% in this run and
still took 5.49× warmed KATch time. The experiment is local and
keyed-visited remains the performance baseline.

The fingerprint follow-up found that the function-returning setup
interface introduced here recompiled silent setup on residual plan
misses. These timings include that regression.
[Follow-up and corrected replay](SILENT-COMPOSITION-FINGERPRINT.md)

| Case | Keyed-visited (ms) | LRU (ms) | Warmed KATch (ms) | LRU change vs baseline |
|---|---:|---:|---:|---:|
| Cycle without `dup` | 0.539 | 0.525 | 0.096 | −2.6% |
| `e4` vs `e5` | 0.653 | 1.009 | 0.413 | +54.6% |
| `e4` vs `e6` | 0.880 | 1.267 | 2.584 | +43.9% |
| Test commutation after star | 1.169 | 1.548 | 1.233 | +32.4% |
| `dup*` vs 12-step approximation | 0.924 | 2.965 | 0.433 | +221.1% |

The checker starts a fresh memo per region check and passes it through
frontier closures on both operands and across residual plan misses.
Each key is an ordered pair of SPPs. A lookup uses exact structural
equality, promotes a hit to the front, and retains at most 15 other
entries. The matrix and single-SPP paths do not call the memo. The
timings measure the net effect of this implementation. They do not
isolate structural comparisons, list maintenance, or retained diagrams.
The previous operand traces establish potential reuse but do not
estimate those costs.

The entries certify equality to `RegionSearch.image`. Lean proves in
`RegionSearch.exploreMemo_eq` that frontier exploration returns the
same store for any memo contents. Prepared closures carry that equation
into the residual plan cache, and `RegionSearch.checkCached_eq` connects
the stateful search to the same exhaustive obligations.
`Full.regionCheck_eq_check` retains its existing statement.

The paired replay ran on CPU 4 with pinned KATch, a persistent JVM,
150 warmup calls per case, seven samples per case and engine, and no
timeout. The runner retained parse and checker clocks separately. The
baseline executable hash, KATch revision and JAR hash, and all 20
input hashes match the archived keyed-visited run. All 700 verdicts
matched the expected answers and all 100 summary medians were verified
against the raw observations. The LRU checker had a lower median than
KATch in 9 of 20 cases in this run.

To reproduce, build `netkat-full-bench` from the local experiment in
`lean/` and save a separate build of the keyed-visited executable.
Then run from the repository root with the pinned KATch checkout.

```sh
python3 benchmarks/full/run.py /path/to/KATch-pinned /path/to/new-results \
  --cpu 4 --regions --baseline-regions /path/to/keyed-visited
```

[Summary](results/silent-composition-lru/summary.csv) ·
[Raw observations](results/silent-composition-lru/observations.csv) ·
[Run manifest](results/silent-composition-lru/manifest.json) ·
[Operand reuse traces](KEYED-VISITED-COMPOSITION-REUSE.md)
