# Matrix product memo experiment

The experiment threaded a 16-slot fingerprint memo with exact equality
through matrix rows and squaring rounds. Lean proved equality to the
original matrix power, and `Full.regionCheck_eq_check` remained valid.
The full-history regressions passed.

A separate diagnostic build marked `RegionSearch.image` noinline and
used Lean's structural equality to assign operand IDs. The debugger
recorded calls to that symbol with a matrix-power frame. These counts
cover the observed image calls, not every internal SPP multiplication
or row join. The two traces contained the following.

| Case | Observed products | Distinct operand pairs | Repeats |
|---|---:|---:|---:|
| matrix-16-reorder | 16 | 8 | 8 |
| matrix-16-missing | 16 | 10 | 6 |

The diagnostic probe changes compilation and cannot establish the exact
hit rate of the production memo. The trace stores tagged Lean naturals
for the schema dimensions and exact structural IDs within each run.

## Decision

The paired CPU 4 run used a warmed KATch JVM, seven samples per case
and engine, and no timeout. All 490 verdicts matched. The candidate
improved 11 of 14 medians, with a median reduction of 0.6%.

| Case | Original ms | Memo ms | Change |
|---|---:|---:|---:|
| matrix-16-reorder | 6.637 | 6.626 | −0.2% |
| matrix-16-missing | 6.140 | 5.884 | −4.2% |
| fuzz100k-144 | 3.905 | 4.128 | +5.7% |
| fuzz100k-214 | 11.413 | 11.418 | +0.0% |

The gain on reorder was negligible and the run showed a regression on
144. The experiment was rejected and the original checker restored.
The rebuilt executable has the same SHA-256 as the pre-experiment
checker. The timing differences are single-run medians and may include
noise.

[Experiment patch, traces, paired results and hashes](results/cpu4-matrix-product-memo/)

## Reproduction

Apply `experiment.patch` to the corresponding local intersection-memo
source state. Build `netkat-full-bench` in the workspace Lake environment
and run the full-history regressions. Use the saved original executable
with `run_extended.py --cpu 4 --baseline-regions PATH` and the pinned
KATch checkout. The runner defaults to 150 warmup calls and seven samples.

For the diagnostic trace, use the original source with
`@[noinline]` added to `RegionSearch.image` and build a separate binary.
Run `trace.gdb.py` with `INPUT`, `TRIAL` and `TRACE` pointing to the
locked postfix input and output files. The script pins the inferior to
CPU 4 and records exact operand IDs using the compiled Lean equality.
