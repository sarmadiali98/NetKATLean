# Visited lookup memo experiment

The CPU 4 debugger trace on `fuzz100k-214` identified structural operands
using Lean equality. Contexts are classified from compiled stack frames.
The trace counts calls to the selected symbols and can omit inlined calls.

| Observed operation | Calls | Selected | Distinct | Repeats |
|---|---:|---:|---:|---:|
| Outer union | 36 | 15 | 11 | 4 |
| Outer insertion union | 59 | 59 | 47 | 12 |
| Silent insertion union | 126 | 92 | 63 | 29 |

Selected outer unions contain at least two diagrams. Selected insertion
unions have unequal operands. Some may still take a zero shortcut.
These are upper bounds on reusable work, and the same operands can occur
in different phases.

The experiment cached outer visited lookups within each novelty pass.
Lean proved the result equal to the original novelty operation, and
`Full.regionCheck_eq_check` and the full-history regressions passed.

The paired CPU 4 run used warmed KATch, seven samples per case and engine,
and no timeout. All 490 verdicts matched. Nine of 14 medians improved,
but `fuzz100k-214` went from 11.338 ms to 11.423 ms, and
`matrix-8-reorder` slowed 4.5%. The experiment was rejected.
The restored executable matches the original hash
`40ae74636623c726730c10aff92dd0714a8c82a92226d0eb39b50e7fcf7825c6`.

The next candidate is reuse of unequal insertion unions during silent
merging. Measure repeats within individual merges and distinguish
zero shortcuts before choosing the cache lifetime.

[Trace, patch and paired evidence](results/cpu4-visited-lookup-memo/)

## Reproduction

Apply the experiment patch to the matching intersection-memo source
state, build `netkat-full-bench`, and run the full-history regressions.
Use `run_extended.py` with the pinned KATch checkout, `--cpu 4`, and
`--baseline-regions` pointing to the original executable.

The trace script runs against the original executable with environment
variables `INPUT`, `TRIAL` and `TRACE` set to the locked postfix input
and output paths. Run GDB on CPUs 0–3 and 5. The script pins the inferior
to CPU 4. Run `summarize.py` to reproduce the counts.
