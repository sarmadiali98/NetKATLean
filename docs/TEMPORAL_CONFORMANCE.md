# Temporal NetKAT scope

The source is the past-time fragment of Temporal NetKAT described in
[Temporal NetKAT, PLDI 2016](https://www.cs.princeton.edu/~dpw/papers/temporal-netkat-pldi-2016.pdf).
The source relation follows the history-update convention in Figure 2.
This is a semantic correspondence by inspection. A formal proof against
a separately mechanized copy of the paper is not claimed.

| Source construct | Lean representation |
|---|---|
| Field predicate | `Formula.atom` with a packet predicate |
| Negation and conjunction | `Formula.neg` and `Formula.both` |
| Last and since | `Formula.previous` and `Formula.since` |
| Field update | `setField`, using the more general `Policy.update` |
| Choice, sequence and iteration | `Policy.union`, `Policy.seq`, `Policy.star` |

Disjunction, ever and history start can be expressed using the primitive
formula constructors. A previous predicate is false on a singleton
history. An update pushes the updated packet even when unchanged.

The Lean source permits arbitrary packet predicates and transformations.
The field-assignment constructor is a specialization. The verified
executable checks operate on uniform finite packet schemas and initialize
the history to a singleton ingress. The semantic definitions also describe
nonempty histories with existing tails.

`assertionCheck_correct` establishes postcondition checking and
`equivalenceCheckAt_correct` establishes equivalence at a specified
ingress. `assertionAll_correct` and `equivalenceAll_correct` quantify over
all finite ingress packets. The compiler simulation is proved in Lean.
The [native differential campaign](../benchmarks/temporal-native/README.md)
checks a restricted port/state fragment against the native instrumented
automaton and prioritized forwarding rules. All 42 cases agree in both
compiler modes. The text adapter and rule simulator are tested empirically.
The native upstream self-test reports an IP-prefix FDD failure outside
this fragment. No general native compiler correctness theorem is claimed.

The [adversarial diagnostic](../benchmarks/temporal-adversarial/README.md)
found seven disagreements in 400 mode-specific observations. Some involve
optimized rules and others involve the instrumented automaton. The latter
source-to-native correspondence remains unresolved.

Two [experimental native patches](../benchmarks/temporal-adversarial/README.md#experimental-native-corrections)
resolve the recorded discrepancies and match a fresh 1,000-case holdout
in both modes. The patches retain alternatives for `last` and preserve
packet-only rules. This is empirical evidence for a candidate workaround.
The upstream compiler remains unmodified and the IP-prefix self-test
failure remains open.

## Review counterexample

See the [compiler bug record and exact experimental correction](TEMPORAL_RULE_BUG.md).

On December 21, 2026, independent review found a failure beyond the
[original experiments](../benchmarks/temporal-adversarial/README.md).
Use source IP 10.0.0.1/32 and port 1, encoded as `(0, 1)` in the two-field
adapter. The native input is

```text
pt<-0;dup;(-(ever(src=10.0.0.2/32)) and last(-(pt=1)));pt<-accept
```

The source updates port to zero and tests a conjunction. The previous
packet still has port 1, so the second conjunct fails. The final accept
assignment is the native success marker. In Lean define the source update
with `setField 1 0`, use `since true` for ever and prove rejection with
`setField_correct` and `previous_cons`. Transfer the result through
`temporalCheckAt_correct`. Here a true checker result means no successful run.

| Review observation | Optimized | No optimization |
|---|---|---|
| Original automaton probe | Reject | Reject |
| Original compiled rules | Accept | Reject |
| Both experimental changes, compiled rules | Accept | Reject |

The original raw rules contain a port-only drop that is absent from the
patched optimized output. Trace coverage and priority through each rule
pass. The [coverage experiment](../benchmarks/temporal-review/README.md) isolates
a vacuous cross-field coverage test in fall-through elimination. A third
experimental change retains the necessary drop on this witness. The earlier two fixes address
the original seven observations only. The IP-prefix self-test is separate.

The review replayed both manifest-matched binaries on CPU 4 against the
saved holdout oracle. Original rules disagreed on 27 default and four
unoptimized observations. Patched rules agreed on both modes. Among 1,000
draws there were 691 distinct rendered inputs and 763 distinct input-ingress
pairs. 294 draws reused an input from the original diagnostic and 431
contained last or ever. These are review observations awaiting a saved
paired replay. The existing holdout runs the patched compiler against a
Python oracle. Its 2,000 observations do not constitute 2,000 Lean checks.

Track reproduction and diagnosis in the [active checklist](EXTENSION_ROADMAP.md#active-checklist).

## Coverage experiment

The later rule must cover the entire current predicate before an equal-action
rule can be removed. Overlap alone is insufficient. The isolated patch
requires every constraint on the later rule to subsume a same-field constraint
on the current rule. The [witness](../benchmarks/temporal-review/README.md)
and focused OCaml tests support this diagnosis for the pinned revision.

The paired replay covers 1,000 saved draws and 48 new distinct programs at
four ingresses. Both variants match the finite oracle on these cases.
This is empirical evidence for the native patch, with no general correctness
claim. The source rejection and public checker result for the witness are
proved in [Lean](../packages/NetKATLean/test_temporal_review.lean).
