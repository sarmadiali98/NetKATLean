# Extension interfaces

## Choose the semantic boundary

| Need | Import | Starting example |
| --- | --- | --- |
| New operation reducible to full NetKAT | `NetKATLean.Full` | [Route](../packages/NetKATLean/examples/route/README.md) |
| Past-time predicates with updates | `NetKATLean.Temporal` | [Temporal](../packages/NetKATLean/examples/temporal/README.md) |
| Packet prefixes with a common process continuation | `DyNetKATLean.PacketPrefixCheck` | [Prefix campaign](../benchmarks/dynet-prefix/README.md) |
| Well-bracketed field saves | `NetKATLean.StacKAT` | [Scoped example](../packages/NetKATLean/examples/stackat/ScopedSave.lean) |

The full-history checker uses uniform finite field domains. General source
predicates and transformations can be supplied as Lean functions. Executable
checking still requires a finite schema and computable inputs.

## Direct translation

1. Define syntax and an independent execution relation, including snapshot
   order and final packets.
2. Translate each constructor into `Full.Program` or `SPPProgram`.
3. Prove both directions of correspondence with `Full.Emits`. Handle
   repetition by induction over finite executions.
4. Use `Full.denote_eq_iff_emits` and `Full.regionCheck_correct` to transfer
   the checker contract. Test equivalent programs and a mutation that
   changes a snapshot while preserving the final packet.
5. Build the separate Route Lake project and run its demo.

## Monitored compilation

Define source truth over histories first. Prove the monitor invariant on
all histories, then prove forward and reverse simulation for primitive
translations. The compiler proof must exclude additional target outputs.
The public Temporal checks initialize memory from a singleton ingress.

For multiple guards, the ordinary frontend collects occurrences. If every
guard is the same known formula, use `sharedGuardCheckAt` with a
`GuardedPolicy`. Its correctness theorem relates the result to `safeAt`.
For explicitly named guards, use `IndexedPolicy` and supply a proof of
`readIndex`-style correctness. Neither interface decides equality of
arbitrary functions. Sharing is explicit and does not change the ordinary
frontend automatically.

## Operational embedding

State which operational observations correspond to packet behavior.
Prove preservation and reflection under the required continuation
hypotheses before using a packet checker. The existing prefix theorem
requires the same continuation on both sides and does not decide arbitrary
communicating-process equivalence.

## Verification

Run the package's `./verify.sh verify` and `./verify.sh consumer-test`.
The latter includes the standalone Route project. Audit public theorem
assumptions and keep native-tool comparisons separate from Lean proofs.
