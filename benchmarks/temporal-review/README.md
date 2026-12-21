# Temporal optimized-rule review witness

Ingress is source 10.0.0.1 and port 1, encoded as (0, 1). The port
assignment pushes (0, 0) onto the history. The previous packet has port 1,
so the conjunction fails regardless of the first conjunct. No source run
succeeds. The native input includes a duplication to represent the update
and an accept marker to distinguish successful executions.

[Lean regression](../../packages/NetKATLean/test_temporal_review.lean)
proves source rejection and the public checker result. A true
`temporalCheckAt` result means no successful execution. Run
`(cd packages/NetKATLean && lake env lean test_temporal_review.lean)`.
The proof uses the public correctness theorem and does not execute the
potentially expensive compiled checker. See
[conformance](../../docs/TEMPORAL_CONFORMANCE.md#review-counterexample)
for the original observations.

## Reproduction and diagnosis

The [CPU 4 observations](results-cpu4/observations.json) include both modes,
automaton and rule verdicts, first matching rules at both witness states,
compiler output and exit codes. Stage dumps are in the same directory.
The unmodified and two-change optimized rules accept, while their automata
and unoptimized rules reject. The isolated coverage experiment rejects in
both modes. The source proof is independent of the native adapter.

In the two-change raw rules, the port-only drop precedes a source-only
drop. These predicates overlap, but the source predicate does not cover
all packets matching the port predicate. The old `is_applicable_to`
uses a universal implication over matching fields, which succeeds
vacuously for different fields. `next_applicable_rule` consequently
reports coverage and `fall_through_elim` removes the port drop because
the actions are equal. The subsequent state rules can then accept the
witness. The candidate requires each field constraint of the later
rule to subsume a constraint of the current rule. Its focused tests cover
different fields, prefix containment, disjointness, wildcard and rule
priority. This is a conservative native experiment, with no formal proof
of the OCaml optimizer. It is not a proposed upstream release.

The [paired replay](campaign-cpu4/manifest.json) compares the two-change
and coverage variants on 1,000 saved draws and 48 new distinct rendered
programs at all four ingresses. The latter have 192 input-ingress pairs,
including nested previous, ever, negation, conjunction, repeated writes,
choice and star. Across both modes and variants there were zero oracle
disagreements on these corpora. The separate witness above still
distinguishes the variants. The Python source oracle is not a Lean proof
for every draw. Original evidence and the upstream IP-prefix self-test
failure remain unchanged.

With the pinned clean native checkout and its OCaml, ocamlbuild,
ocamlfind and ppx_deriving dependencies available, run from the root

```sh
python3 benchmarks/temporal-review/build.py "$NATIVE" /tmp/temporal-review-tools
T=/tmp/temporal-review-tools
python3 benchmarks/temporal-review/reproduce.py /tmp/temporal-review-witness \
  --variant upstream "$T/upstream/tkat" "$T/upstream/native_multi_probe" "$T/upstream/rules_probe" \
  --variant two_changes "$T/two_changes/tkat" "$T/two_changes/native_multi_probe" "$T/two_changes/rules_probe" \
  --variant coverage "$T/coverage/tkat" "$T/coverage/native_multi_probe" "$T/coverage/rules_probe"
python3 benchmarks/temporal-review/campaign.py /tmp/temporal-review-paired \
  --baseline "$T/two_changes/tkat" --candidate "$T/coverage/tkat"
python3 benchmarks/temporal-review/audit.py
python3 benchmarks/temporal-review/test_audit.py
```

The saved ledger hashes bind the observations, not the reproducibility of
binary hashes across build paths or toolchains. Native processes have no
time limit. The paired run records rule outputs once per distinct input
and evaluates the four ingresses in the adapter. The holdout portion
uses the original draw-specific ingress. Timing comparisons are outside
this experiment.
