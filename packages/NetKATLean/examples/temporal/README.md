# Temporal waypoint example

The example specifies a firewall waypoint using a past-time predicate.
The route records the firewall before moving to the exit. The bypass
moves directly to the exit. Both policies use implicit history updates.

From the repository root, run

```sh
cd lean
lake build NetKATLean.Temporal
lake env lean ../packages/NetKATLean/examples/temporal/TemporalWaypoint.lean
```

`firewall_safe` and `bypass_unsafe` prove the source properties.
`checker_accepts` and `checker_rejects` transfer them to the executable
checker through `assertionCheck_correct`.

For your own policies, define a `Policy (FieldDD.Pkt d n)`, use
`setField` for a field assignment and `Formula.previous` or
`Formula.since` for historical tests. Pass the policy, postcondition
and initial packet to `assertionCheck`. The result is true precisely
when all successful executions from that singleton history satisfy
the postcondition. Failure to forward is vacuously safe.

The compiler enumerates packets and finite monitor states. This exact
implementation can be expensive for large schemas or formulas.
The checker does not verify arbitrary infinite histories at ingress.

Use `equivalenceCheckAt` to compare two policies from a specified ingress
packet, or `equivalenceAll` to compare them over all ingress packets.
These checks compare complete output histories. `assertionAll` checks a
postcondition at every ingress. The corresponding correctness theorems
are exported from the same import.

The `#guard` regressions in `test_temporal_indexed.lean` execute positive
and negative checks with multiple predicates. The tutorial's theorem
examples can also be checked without evaluating the potentially expensive
compiled search.
