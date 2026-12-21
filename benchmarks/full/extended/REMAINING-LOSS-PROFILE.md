# Remaining losses with the intersection memo

The active checker was unchanged. The CPU 4 profile sampled 320 stacks per
case and separately counted entries into selected compiled symbols. All 2,903
profile verdicts matched the locked inputs. The timing figures below come
from the [warmed KATch confirmation run](results/cpu4-intersection-memo/confirmation/summary.csv),
with seven samples per engine and case. Debugger timings are unsuitable for
performance comparisons.

| Case | Lean ms | KATch ms | Gap ms | Lean / KATch |
|---|---:|---:|---:|---:|
| fuzz100k-214 | 11.534 | 4.469 | 7.065 | 2.58 |
| matrix-16-reorder | 6.353 | 0.855 | 5.498 | 7.43 |
| matrix-16-missing | 5.996 | 1.109 | 4.887 | 5.40 |

## Attribution

The following phases are mutually exclusive. Counts include samples outside
region control. Nested frame counts overlap and describe attribution only.

| Phase | 214 | Reorder | Missing |
|---|---:|---:|---:|
| Matrix power | 0 | 185 | 186 |
| Base matrix | 0 | 63 | 72 |
| Selector | 0 | 10 | 9 |
| Snapshot partition | 81 | 0 | 0 |
| Silent frontier | 113 | 0 | 0 |
| Final comparison | 10 | 1 | 1 |
| Other silent setup | 6 | 22 | 23 |
| Apply closed | 0 | 4 | 2 |
| Other | 110 | 35 | 27 |

On the matrix cases, 173 of 185 and 170 of 186 power samples include
SPP multiplication. Sparse composition appears on 173 and 169 samples.
The breakpoint pass observed four square-map entries across the two
operands and 74 join-row entries per case. The base matrix also spends
63 and 72 samples inserting diagrams. The missing-write case rejected on
its first final comparison, with no snapshot partition.

On 214, 77 of 81 partition samples include region combination. The memo
has 171 lookup entries and 149 entries into the probed combine symbol
across the whole check, including non-partition work. In the silent frontier,
51 samples include novelty, 44 include successor merging, and 40 include
region combination. Another 110 samples fall outside the named phases,
including 37 with insertion, 33 with union and 32 with novelty. These
counts can overlap. Final comparison accounts for ten samples.

## Next experiment

First trace exact multiplication operands during matrix squaring across
rows and rounds. Test a bounded composition memo scoped to one matrix
closure if structural repeats are substantial. The existing silent-frontier
composition memo and snapshot intersection memo do not cover the
`SilentSquare.square` step. A proof can reuse `RegionSearch.memoDiagram`
with `image` and establish equality to the existing square before using
`SilentSquare.apply_power`. Measure misses and retention as well as hits
before deciding whether to keep it. The profile establishes multiplication
cost, and leaves cross-row reuse unmeasured.

For 214, the next separate candidate is sharing the grouped visited lookup
and union work in the outer and silent novelty paths. Trace repeated
per-control unions first. The remaining partition combinations still cost
time, but the frontier and outer work merit attention before another
partition traversal rewrite.

## Reproduction

The [raw stacks, call traces, summaries and manifest](results/cpu4-remaining-loss-profile/)
record the binary and input hashes. Build the unchanged checker with
`(cd lean && lake build netkat-full-bench)`. From the repository root,
set `scratch` to a fresh directory and run the following. GDB runs off
CPU 4 and its inferior is pinned to CPU 4. No timeout is imposed.

```bash
scratch=$(mktemp -d)
bin="$PWD/lean/.lake/build/bin/netkat-full-bench"
sampler="$PWD/benchmarks/full/results/frontier-shared-profile/sample.gdb.py"
counter="$PWD/benchmarks/full/extended/results/cpu4-loss-profile/count.gdb.py"
for entry in fuzz100k-214:600 matrix-16-reorder:1100 matrix-16-missing:1200; do
  name=${entry%:*}
  export DYNETKAT_PROFILE_INPUT="$PWD/benchmarks/full/extended/results/cpu4/inputs/$name.postfix"
  export DYNETKAT_PROFILE_COUNT="${entry#*:}"
  export DYNETKAT_PROFILE_TRIALS="$scratch/$name.trials.csv"
  export DYNETKAT_PROFILE_STACKS="$scratch/$name.stacks.jsonl"
  export DYNETKAT_PROFILE_CALLS="$scratch/$name.calls.jsonl"
  taskset -c 0-3,5 gdb -q -nx -batch -x "$sampler" "$bin"
  export DYNETKAT_PROFILE_TRIALS="$scratch/$name.count-trial.csv"
  taskset -c 0-3,5 gdb -q -nx -batch -x "$counter" "$bin"
done
out=benchmarks/full/extended/results/cpu4-remaining-loss-profile
# Use a fresh output directory with source-manifest.json copied from
# results/cpu4-intersection-memo/confirmation/manifest.json.
python3 "$out/summarize.py" "$scratch" "$bin" "$out"
```
