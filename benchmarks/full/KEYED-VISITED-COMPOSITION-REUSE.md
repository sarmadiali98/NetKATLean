# Repeated SPP operands across silent closure calls

A memo that lasts for an entire region equivalence check can reuse more
compositions than one that ends after each silent closure. On the cycle
without `dup`, 10 of 32 ordered operand pairs repeated, all across the
two silent closures. Of the four cases, only `e4` versus `e6` repeated
operand pairs within a single closure.

| Case | Closures | Images | Distinct pairs | Repeats within one closure | Additional repeats across closures | Total repeats |
|---|---:|---:|---:|---:|---:|---:|
| Cycle without `dup` | 2 | 32 | 22 | 0 | 10 | 10 (31%) |
| `e4` vs `e5` | 6 | 32 | 13 | 0 | 19 | 19 (59%) |
| `e4` vs `e6` | 6 | 44 | 13 | 12 | 19 | 31 (70%) |
| Test commutation after star | 8 | 42 | 16 | 0 | 26 | 26 (62%) |

I simulated a least-recently-used cache starting empty for each
equivalence check. The key is the ordered pair of whole input diagrams.
The simulation counts candidate root hits and does not model execution
time, memory overhead, or misses in other SPP operations.

| Case | 4 entries | 8 entries | 16 entries |
|---|---:|---:|---:|
| Cycle without `dup` | 0 | 0 | 10 |
| `e4` vs `e5` | 0 | 6 | 19 |
| `e4` vs `e6` | 12 | 18 | 31 |
| Test commutation after star | 0 | 16 | 26 |

Sixteen entries captured all observed repeats on these traces. Even
with 22 distinct pairs, the cycle's repeat distances were short enough
for that capacity. These counts justify testing a verified composition
memo shared across silent closures within one region check. They do
not establish its speedup. A timed comparison would need to include
memo lookup and eviction costs, check for regressions on all 20 cases,
and retain the same exact composition semantics.
[Reuse totals](results/keyed-visited-composition-reuse/reuse-summary.csv) ·
[Per-closure counts](results/keyed-visited-composition-reuse/by-closure.csv) ·
[Ordered operand traces](results/keyed-visited-composition-reuse/operand-traces.jsonl)

## Method

The native binary matched the keyed-visited manifest hash. GDB 17.1 ran
two fresh checks per case, pinning each inferior to CPU 4. Each input
hash matched the workload manifest. The probe recorded
`RegionSearch.image` entries under `applyFrontier`, excluding successor
images in outer region search and restrictions for final-packet
comparison. The four fixtures have one field. Each captured image is
therefore the only positive-depth composition for that call, since
recursive composition drops to the leaf case.

The probe assigned operand IDs with the linked Lean
`SPP.deq` decision procedure. It retained references during the check
to keep addresses from being recycled. Distinct addresses could still
receive the same ID. Each event records the closure ordinal and the
left and right IDs. A within-closure repeat matches a pair already
seen in that closure. An additional cross-closure repeat matches a pair
from an earlier closure on its first occurrence in the current one.
All eight verdicts matched expectations, and the two runs per case
produced identical traces and the same image counts as the prior
breakpoint profile. These debugger runs are diagnostic. Retention and
debugger calls affect execution, so they supply no timing measurements.
[Diagnostic manifest](results/keyed-visited-composition-reuse/manifest.json) ·
[GDB probe](results/keyed-visited-composition-reuse/trace-operands.gdb.py) ·
[Earlier breakpoint profile](KEYED-VISITED-COMPOSITION-PROFILE.md)

To reproduce, generate the postfix inputs with the full-history runner
and point the probe at one of the recorded cases. The probe uses the
x86-64 System V calling convention and Lean 4.19.0 runtime layout of
the recorded executable. Use a fresh process and a distinct output
path for each trial.

```bash
export DYNETKAT_PROFILE_INPUT=/path/to/inputs/upstream-cycle-delete-dup.postfix
export DYNETKAT_PROFILE_OPERANDS=/tmp/cycle-operands.json
taskset -c 0-3,5 gdb -q -nx -batch \
  -x benchmarks/full/results/keyed-visited-composition-reuse/trace-operands.gdb.py \
  lean/.lake/build/bin/netkat-full-bench
```
