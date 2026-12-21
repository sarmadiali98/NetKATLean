# Temporal NetKAT compiler bug: fall-through elimination loses a drop rule

Recorded December 21, 2026. The optimized OCaml compiler for
[Temporal NetKAT, PLDI 2016](https://doi.org/10.1145/2908080.2908108)
generated forwarding rules that accept a packet rejected by its own
instrumented automaton and by our formalized source semantics.

Git blame attributes the coverage test in
[src/fdd.ml, lines 475 to 478](https://github.com/rabeckett/Temporal-NetKAT/blob/829d1847c18d77f40501fe4d988eec6e7867c94d/src/fdd.ml#L475-L478)
to Ryan Beckett's April 18, 2016 commit
`829d1847c18d77f40501fe4d988eec6e7867c94d`. We reproduced the failure
on that revision more than ten years later. This dates the code. Prior
discovery, disclosure, deployment and security impact are unknown.
A zero-day classification would go beyond the evidence.

## Reproducer and source proof

Use [this exact input](../benchmarks/temporal-review/input.tkat) with
source 10.0.0.1/32, port 1 and initial native state 1. The Lean ingress
is (0, 1) on the two-field, two-value schema.

```text
pt<-0;dup;(-(ever(src=10.0.0.2/32)) and last(-(pt=1)));pt<-accept
```

The adapter uses the assignment and duplication to represent one source
update. The final assignment marks success. After the update the current
port is 0 and the previous port is 1. The source IP has never been
10.0.0.2, so the first conjunct holds. The second requires the previous
port to differ from 1 and fails.

Differential testing exposed the disagreement. In the
[Lean regression](../packages/NetKATLean/test_temporal_review.lean),
`TemporalReview.noRun` uses `setField_correct` and `previous_cons` to
exclude every output history. `TemporalReview.checkerRejects` applies
`temporalCheckAt_correct` to prove the checker returns true, meaning
no successful execution. This is a theorem-derived verdict. The native
text adapter, rule simulator and OCaml patch remain outside the proof.

## Where the verdict changed

The raw rules use first-match priority. For this ingress, the first
two guards fail and the third rule, `[pt=1] ==> drop`, rejects.
There are two separate ways this protection disappeared.

1. [Pinned upstream](../benchmarks/temporal-review/results-cpu4/upstream-stages.txt)
   calls `remove_without_state` before fall-through elimination. It removes
   nonempty packet-only predicates, including the port drop.
2. [With the first two changes](../benchmarks/temporal-review/results-cpu4/two_changes-stages.txt),
   the port drop survives filtering but disappears in `fall_through_elim`.
   The next overlapping rule is `[src=167772162/32] ==> drop`.
   That IP is 10.0.0.2. Both actions drop, but the later rule misses
   this ingress. The first optimized stage already accepts. Tag reduction
   leaves that verdict unchanged.

With the port drop gone, the state-1 rule sets state 2 and port 0.
The state-2 rule then writes the accept marker. The
[observations](../benchmarks/temporal-review/results-cpu4/observations.json)
record the matching rules, exit codes and both modes.

## Exact experimental correction

The [combined patch](../benchmarks/temporal-review/coverage-experiment.patch)
applies to a disposable copy of the pinned revision. The first two changes
were already present in the [earlier experiment](../benchmarks/temporal-adversarial/experimental-cpu4/pruning-and-rules.patch).

1. In `src/automata.ml` line 459, require `final_loop &&` before the
   accepting-transition pruning condition. This retains continuing
   alternatives for earlier history cases. The original automaton already
   rejected this witness.
2. In `src/fdd.ml` line 538, call `fall_through_elim rules` directly,
   retaining packet-only guards.
3. In `src/fdd.ml` line 475, replace the nested universal comparison
   in `is_applicable_to` with the following coverage check.

```ocaml
let is_applicable_to required observed =
    List.for_all (fun fv ->
        List.exists (fun fv' ->
            compare_field fv fv' = 0 && subsumes_value fv fv') observed) required
```

`next_applicable_rule` skips disjoint rules and stops at the first
overlap. It passes the later predicate as `required` and the earlier
one as `observed`. The old comparison succeeded whenever fields differed,
so a port constraint alone appeared to imply a source-IP constraint.
Now each later constraint must have a same-field witness in the earlier
predicate, and the later value must include the earlier value. A broader
later prefix can cover a narrower earlier prefix. Partial overlap blocks
elimination even if a subsequent rule would cover the earlier predicate.
Only full coverage and equal actions allow removal. The
[corrected stages](../benchmarks/temporal-review/results-cpu4/coverage-stages.txt)
retain the port drop.

| CPU 4 witness | Automaton in both modes | Optimized rules | Unoptimized rules |
|---|---|---|---|
| Pinned upstream | Reject | Accept | Reject |
| First two changes | Reject | Accept | Reject |
| All three changes | Reject | Reject | Reject |

The [12 focused checks](../benchmarks/temporal-review/CoverageTest.ml)
exercise coverage, disjointness and priority. Both experimental variants
also matched the finite Python oracle on 1,000 saved draws and 192 new
program-ingress pairs in each mode. That replay alone would have missed
this defect. Keep the separate witness as a regression.

## Verify from the repository root

```sh
(cd packages/NetKATLean && lake env lean test_temporal_review.lean)
python3 -B benchmarks/temporal-review/audit.py
```

The audit reads saved evidence. For fresh builds and CPU 4 execution,
follow the [native replay instructions](../benchmarks/temporal-review/README.md).
The correction remains local and experimental. General optimizer correctness
and the separate upstream IP-prefix self-test failure remain open.
This finding concerns the native Temporal compiler. KATch and Lean's
full NetKAT checker were unchanged.

## Public history search

The public search found no matching report or fix. The
[upstream repository](https://github.com/rabeckett/Temporal-NetKAT)
still points to the April 2016 commit. Its
[issues](https://github.com/rabeckett/Temporal-NetKAT/issues?q=is%3Aissue)
and [pull requests](https://github.com/rabeckett/Temporal-NetKAT/pulls?q=is%3Apr)
were empty when checked. The [only listed fork](https://github.com/aaglenn/Temporal-NetKAT)
had the same branch tip. GitHub's public commit comments were empty.
Searches for the function names, fall-through elimination, compiler bugs
and errata found no matching public account. The
[paper](https://www.cs.princeton.edu/~dpw/papers/temporal-netkat-pldi-2016.pdf#page=13)
describes fall-through elimination.

This search cannot establish discovery priority or exclude private reports,
unindexed work and unlisted forks. No authors were contacted.
