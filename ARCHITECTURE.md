# Architecture and decisions

## Layers and entry points

- **KATLean** provides the abstract Kleene algebra with tests interface and
  Boolean tests. `KATLean.Native` adds guarded-language syntax, symbolic
  partial derivatives and a verified equivalence decision over KAT.
- **NetKATLean** instantiates the packet model, history semantics, packet
  axioms and symbolic checking. The dup-free algebraic pipeline exposes
  `netkatEquiv` and `netkatIsZero` to DyNetKAT. The independent verified
  `SPP.check` is the accelerated dup-free benchmark engine.
- **DyNetKATLean** builds the admitted-program SOS, normalization,
  equational and certified analysis layers on NetKATLean. The
  [existing architecture reference](docs/ARCHITECTURE.md) details E_NK,
  E_DNK, graph tables and the historical compatibility surfaces. The
  integration CLI target is `dynetkat` in [lean/lakefile.toml](lean/lakefile.toml).
  **StacKAT** has an opt-in core under `NetKATLean.StacKAT`. It defines
  the PLDI 2025 relational semantics with an unbounded stack and a certified
  executable evaluator for star-free expressions. The stack-free fragment
  also translates to NetKAT, with a certified equivalence checker that
  supports star. Neither checker decides general StacKAT equivalence.
  The paper's automaton canonicalization and equivalence algorithm remain
  unimplemented.

## Full NetKAT decisions

1. **Opt-in boundary.** `import NetKATLean.Full` exposes history-sensitive
   algebra and checking. Preserve the dup-free package and its released
   benchmark contract. The generic reference uses finite, potentially
   field-dependent schemas. The current SPP-backed engines use uniform
   finite fields `Fin d → Fin n`.
2. **Observable behavior.** A trace consists of snapshots in execution order
   and a final packet. `dup` emits the current packet, then execution
   continues with the same packet. Tests and writes are silent. The
   [trace theorem](packages/NetKATLean/NetKATLean/Full/Trace.lean) connects that
   model to nonempty packet-history denotation for an arbitrary existing
   history tail.
3. **Reference search.** The [instruction automaton](packages/NetKATLean/NetKATLean/Full/Automaton.lean)
   uses finite partial-derivative control. It closes silent transitions,
   follows observable snapshots, and compares the sets of final packets
   at reachable powerset pairs. The finite control and packet carriers
   bound saturation. There is no history-depth cutoff.
4. **Symbolic regions.** A [region obligation](packages/NetKATLean/NetKATLean/Full/Regions.lean)
   associates a residual-control pair with an SPP packet region. Search
   starts with the region for all inputs, subtracts packets already
   visited for each pair, and compares final-packet relations on that
   pair's region. Partition the joint input/snapshot relation by exact
   residual subsets *before* taking forward images. Projecting earlier
   could conflate snapshots from different inputs. The executable
   `regionCheck` uses diagrams at input and snapshot boundaries. Its
   concrete interpretation is used in proofs.
5. **Exact closure paths.** If both operands factor into a silent
   block followed by one terminal snapshot, compare their compiled SPPs
   directly. The [terminal-snapshot proof](packages/NetKATLean/NetKATLean/Full/TerminalSnapshot.lean)
   shows that the snapshot records the block's output. In schemas with at
   most two fields, a star following a trailing field equality or complete
   packet test uses `SPP.seqStar` to close the compiled ingress relation
   under the body while retaining each input's reachable outputs. Other
   stars in this compiler use `SPP.star`. For programs that require the
   outer region search, choose per operand using the syntactic silent
   graph. Select [matrix squaring](packages/NetKATLean/NetKATLean/Full/SilentSquare.lean)
   for an explicit self-loop where Boolean squaring introduces no new
   control pairs, counting identity edges implicitly. Select grouped
   frontier closure otherwise. The frontier keeps one accumulated SPP
   per visited control. Lean proves that lookup and merging preserve the
   decoded visited relation and finite saturation. The selection rule is
   conservative because packet guards may eliminate structural edges.
   After finding a silent self-loop, the prepared checker assigns stable
   control indices and checks two-step adjacency using array row lookups.
   Lean proves the indexed selector agrees with the structural rule.
   It requires no timing data.
6. **Share invariant work.** Extract each control's labeled edges once
   per operand during silent setup. Instruction collection, graph-row
   compilation, and closure selection use those same certified rows.
   Prepare either the matrix closure or the frontier control list and
   bound once per operand. Return prepared closures in structures to
   keep setup outside the compiled residual search.
   Reuse each residual pair's transition partition and
   final-packet relations in one plan. The successor partition is computed
   on demand and memoized. The
   [region search](packages/NetKATLean/NetKATLean/Full/RegionSearch.lean)
   uses equality-certified cache lookups and checks final-packet agreement
   on the current frontier before forcing its successors.
   `RegionSearch.checkCached_eq` equates this check with checking every
   obligation of the exhaustive region search. The composition memo
   threads 16 direct-mapped slots across frontier closures within one
   check. A mixed fingerprint selects the slot.
   A hit requires exact equality of the ordered SPP operands.
   `RegionSearch.exploreMemo_eq` certifies the frontier result
   independently of memo state.
   Each snapshot partition starts a separate 16-slot intersection memo.
   Lean proves the memoized traversal returns the same obligations as
   the uncached partition.

The proof chain ends in `Full.regionCheck_eq_check` and
`Full.check_correct`. Verified relation intersection and left difference
live in [SPPRegions.lean](packages/NetKATLean/NetKATLean/Core/SPPRegions.lean).
The previous [hybrid symbolic checker](packages/NetKATLean/NetKATLean/Full/Symbolic.lean)
is retained as a separate comparison point.

## Evidence boundaries

The [dup-free artifact](benchmarks/dup-free/FROZEN.md) and
[full-history benchmark](benchmarks/full/README.md) have separate corpora,
KATch revisions and protocols. The full harness compares direct policy
equivalence with matched finite input guards. Its observations support
performance and verdict agreement on that workload. Lean theorems
establish checker correctness for the stated semantics. Keep timing
evidence, theorem claims and native NKPL feature coverage distinct.


## Experimental packet projection

`NetKATLean.Core.PacketProjection` provides direct recursive domain, range,
image and preimage operations on SPP diagrams. Each operation returns a
certificate of its exact relational meaning. The implementation traverses
field branches and can enumerate all field values, so it remains opt-in.
The production checker continues to use its existing operations until
representative timing establishes a benefit.


The experimental `NetKATLean.Core.SingletonProduct` recognizes diagrams
with one first-field output per input. It composes only that output's
continuations and returns a certified product. Failed recognition leaves
the general product available. The specialization was tested in the
checker and rejected after mixed results on Increment and Flip.


`NetKATLean.Core.FieldProgram` compiles sequences and choices of tests
and writes on one field using a finite relation. Its translation to
NetKAT is proved correct. It remains opt-in after slower synthetic
compilation measurements.

## Temporal extension boundary

The [extension roadmap](docs/EXTENSION_ROADMAP.md) prioritizes an opt-in
Temporal NetKAT fragment over the full-history layer. Monitor correctness
and compilation preservation must be proved separately from checker
correctness. The existing full checker remains unchanged by this work.

The temporal predicate evaluator also has a formula-indexed finite memory
representation in `Temporal.Finite`. Its invariant connects each node to
source evaluation. Policy translation and projection preservation remain
separate obligations.

The temporal frontend collects guard occurrences and bundles their
finite memories. `Temporal.Indexed` proves simulation for arbitrary
target outputs from coherent histories. `Temporal.Uniform` encodes
memory in one extra uniform field, enabling `Full.regionCheck`.
`Temporal.Assertions` and `Temporal.Equivalence` establish the
singleton-ingress contracts. `Temporal.Global` enumerates all ingress
packets. The compiler is exact and may require large enumerations.

## Structured StacKAT and prefix reuse

`StacKAT.Scoped` permits nested field saves and restores. The source
embedding uses the paper's finite field-indexed push and pop operations.
Its erasure theorem preserves the relation on arbitrary stacks, and its
checker reuses the stack-free NetKAT reduction. Arbitrary unbalanced stack
operations remain outside the executable equivalence checker.

`DyNetKATLean.PacketPrefixCheck` transfers NetKAT equivalence to
bisimilarity of prefixes with the same DyNetKAT continuation. The theorem
does not decide equivalence of arbitrary communicating processes.

The standalone [route example](packages/NetKATLean/examples/route/README.md)
defines independent snapshot traces and proves translation preservation.
The [native Temporal campaign](benchmarks/temporal-native/README.md) tests
a restricted external text adapter and compiled rule simulator. These
external programs remain outside the Lean proof boundary.

The [native Temporal experiments](benchmarks/temporal-adversarial/README.md#experimental-native-corrections)
test two changes to disposable upstream copies. They retain alternatives
for previous-state queries and preserve packet-only rule guards. The
candidate native patches match a separate finite holdout. They have no
effect on the verified Lean compiler or checker and carry no general
native correctness proof. A [later counterexample](docs/TEMPORAL_CONFORMANCE.md#review-counterexample)
survives both patches in optimized mode.

## Extension interfaces and costs

Use the route example for direct trace-preserving translations, Temporal
for compilation with coherent auxiliary state, and DyNetKAT for lifting
packet equivalence into operational semantics. The accelerated schema
uses one finite value domain. A heterogeneous encoding would need a proof
that guards restrict inputs and that translated operations preserve validity.

Temporal `bundle` adds a conjunction per guard occurrence and a final
dummy atom. By `MemoryFin.width`, a list of k atomic occurrences has
width 2 × 4^k. This counts possible encodings, including unreachable ones.
`constantCandidate` enumerates packets to recognize arbitrary constant
functions. `equivalenceAll` enumerates singleton ingresses. Track these
costs separately when evaluating any new representation. Preserve source
semantics, the simulation chain and the public checker contracts.

## Explicit temporal guard sharing

`Temporal.SharedGuard` accepts a `GuardedPolicy` with one temporal
formula shared by all guards. It translates through the indexed frontend
and reuses its simulation theorem. `sharedGuardCheckAt_correct` connects
the result to the same source safety predicate. The ordinary frontend
continues to collect occurrences independently. No equality of arbitrary
packet predicates is assumed. The [scaling suite](benchmarks/temporal-scaling/README.md)
measures the explicit interface against the occurrence-based frontend.
