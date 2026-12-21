# Extension roadmap

Paper writing remains on hold. Preserve the frozen dup-free artifact and
unrelated `tmp/` files. Work locally until explicitly authorized to publish.

## Active checklist

Updated December 21, 2026. Work in phase order. Check off a task only
after recording the command, outcome, evidence location and remaining
limitations in [PROGRESS.md](../PROGRESS.md). For failed experiments,
retain the evidence and document the decision. Keep historical archives
immutable. Estimates assume one developer and exclude paper writing.

### 1. Resolve Temporal evidence gaps (4 to 8 days)

- [x] **T1** Save the [review counterexample](TEMPORAL_CONFORMANCE.md#review-counterexample)
  in a new fixture directory. Prove no successful source execution and
  the public checker verdict in Lean. Audit assumptions. Exercise the proof
  in package verification and keep an executable regression where feasible.
- [x] **T2** Reproduce the witness on CPU 4 in both modes of pinned upstream
  and the two-change variant. Capture ingress, raw input, source verdict,
  automaton, rule stages, first matching rules, tool hashes and exit status.
  Separate adapter failures from compiler disagreements. Keep the original
  and experimental evidence separate.
- [x] **T3** Trace the missing drop through state filtering, fall-through
  elimination and tag reduction. Check whether a later predicate covers
  every packet of the earlier predicate. Test partial overlap, disjoint
  guards and full coverage. Treat any fix as an isolated experiment.
- [x] **T4** Save a paired replay of the existing holdout. Generate a new
  locked corpus disjoint by rendered input, with deeper nested past-time
  operators, negation, conjunction, repeated writes, choices and loops.
  Exercise all four ingresses on the two-by-two schema. Report unique
  programs, pairs, operator coverage and per-mode discrepancies separately.
- [x] **T5** Check minimized witnesses in Lean. Distinguish oracle-only
  results, Lean executions, saved-ledger audits and fresh native runs.
  Test that changed expected verdicts, missing cases and corrupted evidence
  fail validation. Preserve the separate upstream prefix self-test failure.

Evidence: [review reproduction and diagnosis](../benchmarks/temporal-review/README.md),
[paired replay](../benchmarks/temporal-review/campaign-cpu4/manifest.json),
and [conformance boundaries](TEMPORAL_CONFORMANCE.md). The five earlier
minimized edges were checked by the executable Lean campaign. The new
witness has a source proof and a theorem-derived checker verdict.

**Exit** when every known disagreement has a reproducible witness, a
source justification and a documented classification or explicit open
question. Upstream agreement is unnecessary for Lean correctness.

### 2. Finish implementation and reuse (2 to 4 weeks)

- [x] **I1** Lock a scaling suite for repeated guards, nested formulas,
  nonconstant field updates, multiple fields and stars. Record baseline
  time, peak memory, monitor width, reachable states where measurable,
  generated program size and default stack behavior.
- [x] **I2** Profile one representation improvement at a time. Start with
  repeated subformulas or redundant combinational memory. Consider direct
  recognition of constant updates. Prove simulation and preserve public
  correctness theorems. Retain the reference and report regressions.
- [x] **I3** Supply a standalone Route Lake project with its own manifest,
  toolchain, source semantics, translation, proof, executable and tests.
  Add a non-reflexive positive equivalence and a mutation with equal final
  packets and different histories. Build independently in CI.
- [x] **I4** Document stable imports and proof patterns for direct translation,
  monitored compilation and operational embedding. Separate prototypes
  and historical experiments. Explain uniform finite schema limitations.

Evidence: [scaling measurements](../benchmarks/temporal-scaling/README.md),
[shared guard proof](../packages/NetKATLean/NetKATLean/Temporal/SharedGuard.lean),
and [standalone Route project](../packages/NetKATLean/examples/route/README.md).
[Extension interfaces](EXTENSION_INTERFACES.md) documents proof patterns and boundaries.
Explicit sharing supports one known guard. Automatic deduplication of arbitrary
packet predicates remains outside scope.

**Exit** when representative scaling cases run on the default stack,
costs and limits are reported, theorem audits and release verification
pass, and a new consumer can extend Route without library edits.

### 3. Final evaluation (1 to 3 weeks)

- [x] **E1** Freeze the implementation snapshot and lock an independent
  network corpus. Rerun headline workloads in new directories. Preserve
  the frozen 384, original 20 and extended 14 separately. Include losses,
  absolute times, sample counts and provenance.
  [Local evaluation](../benchmarks/evaluation/README.md) records the snapshot,
  new network lock, separate replays and audit results.
- [x] **E2** Run a current DyNetiKAT subset covering communication,
  distributed control and FatTree updates with safe and unsafe outcomes.
  Distinguish historical Campaign D and common-continuation prefix checks.
  [Current conformance run](../benchmarks/dynet-evaluation/README.md)
  records 30 matching observations across seven inputs, including two
  violated properties. The all-properties input repeats individual groups.
- [x] **E3** Separate parsing, guards, cache policy, witness construction
  and checker time. Qualify StacKAT ratios by fragment and unequal output
  work. Keep Temporal compilation and checking times separate. Compare
  KATch only for supported encodings and preserve native algorithms.
  [Phase accounting](../benchmarks/phase-evaluation/README.md) records
  instrumented native witness search, cache clearing and staged Lean checks.
  Native guard execution remains inside automaton construction or checking.

**Exit** when each reported number can be regenerated from a named ledger,
protocol and exact workload, and independent case counts accompany repeats.

### 4. Artifact engineering (2 to 3 weeks)

- [x] **A1** Review licensing and third-party redistribution. Inventory the
  archive against required sources, untracked examples and evidence.
  Provide versioned metadata, checksums and an archival release plan.
  [Review and release plan](ARTIFACT_RELEASE_PLAN.md) records the internal
  candidate inventory and unresolved redistribution blockers. Public release
  remains blocked pending rights-holder and upstream review.
- [x] **A2** Align Python requirements with tested versions. Check an
  uncached build on an independent machine or hosted CI runner. Supply a prebuilt offline
  image and verify it without network or developer caches.
  The [local clean-build report](A2_CLEAN_BUILD.md) records the completed
  version checks, uncached build, exported image and offline verification.
  [Hosted CI](https://github.com/sarmadiali98/NetKATLean/actions/runs/50837762766)
  passed the uncached integration build and network-disabled verification.
  The local archive was loaded and checked locally. Archive distribution
  remains subject to the licensing review.
- [ ] **A3** Provide smoke, proof, audit, examples, quick and full replay
  commands with measured resources. Include frozen, full, extended and
  adversarial evidence in offline audits and CI. Distinguish evidence
  integrity from expected verdicts and fresh execution.
- [ ] **A4** Create a claim index linking each theorem, assumptions,
  implementation, input, command, raw result and limitation. Check links
  and examples against the distributed archive. Recheck target-year criteria.

**Exit** when a fresh extraction supports every documented reviewer path.
Aim for smoke under two minutes and quick replay under fifteen minutes on
a specified prepared host. These are usability goals, never checker deadlines.

### 5. Independent mock evaluation (1 to 2 weeks)

- [ ] **M1** Arrange independent trials with a Lean user and a networking
  researcher. Record installation, reproduction and extension obstacles.
- [ ] **M2** Have a new Lean user add a primitive, semantics, translation,
  proof and positive and negative tests. Aim for two hours unaided.
- [ ] **M3** Correct blockers and repeat the failed steps from a clean archive.

**Exit** when both reviewers complete their assigned workflows unaided.

### Deferred work

Keep DyNetKAT and Temporal as primary applications and scoped StacKAT
as an optional reduction. Defer general stack equivalence, quantitative
and concurrent languages, routine micro-optimization and a graphical
frontend. Revisit heterogeneous schema embeddings if a concrete consumer
needs them. Require a distinct semantic benefit before expanding scope.

[Temporal NetKAT](https://collaborate.princeton.edu/en/publications/temporal-netkat/)
extends predicates with past-time finite-trace logic. Its
[reference implementation](https://github.com/rabeckett/Temporal-NetKAT) is a
comparison target. The [restricted native campaign](../benchmarks/temporal-native/README.md)
matches 42 cases in both compiler modes. Its source adapter is tested empirically.

## Independent extension tutorial

The [waypoint tutorial](../packages/NetKATLean/examples/waypoint/README.md)
provides a standalone consumer that defines a waypoint recording operation,
translates it to assignment followed by `dup`, proves the emitted snapshot
and final packet, and checks a route against a bypass with the same final
packet. Show how to import `NetKATLean.Full` and use
`Full.regionCheck_eq_check` and `Full.check_correct`. Include positive and
negative tests and a reproducible build command.

Use the existing temporal firewall example alongside Route. Prove that monitor state agrees with the observed snapshots,
that compilation preserves projected behavior, and that the verification
query detects precisely violating executions. State whether initial history
is empty or supplied to the monitor. Do not assume the existing checker
directly evaluates temporal predicates.

## Completion and evidence

Keep temporal imports opt-in. Test boundary cases including empty history,
current versus previous packet, loops, and distinct histories with equal
final packets. Separate proved correctness, reference agreement, and timing
claims. Add standalone consumer and CI coverage before packaging. Consider
artifact optimization only after the implementations and tutorial are stable.

## Current implementation

The opt-in `NetKATLean.Temporal` interface provides source semantics,
finite memory for past-time formulas, and compilation to full NetKAT.
`temporalCheckAt_correct` proves absence of successful executions from
a singleton ingress history. `assertionCheck_correct` proves universal
postconditions and `equivalenceCheckAt_correct` proves equivalence at
a specified ingress. `assertionAll` and `equivalenceAll` range over all
finite ingress packets. See the [temporal example](../packages/NetKATLean/examples/temporal/README.md).

The frontend collects distinct occurrences of guards without requiring
decidable equality of formulas. Compilation uses a uniform extra field
for finite memory. The source accepts arbitrary packet functions as
updates, with `setField` providing field assignments. The implementation
uses a monitor-only dispatch for constant updates and enumerates packet and
memory combinations for other updates. Both paths have simulation proofs.

The [scope and source correspondence](TEMPORAL_CONFORMANCE.md) records
the semantic boundaries. The [native comparison](../benchmarks/temporal-native/README.md) uses the
pinned upstream compiler and an instrumented automaton probe. The upstream
self-test prints an IP-prefix FDD failure. The standalone
[recording tutorial](../packages/NetKATLean/examples/route/README.md) adds
independent trace semantics and a checker theorem.

## Independent assessment and decisions

- Keep DyNetKAT and Temporal NetKAT as the principal applications. Retain
  StacKAT as an optional verified fragment. Defer full StacKAT, probability,
  concurrency and weighted semantics until the active checklist is complete.
- The strongest reuse test is an independent package defining its own
  syntax, semantics, translation and preservation theorem. Expand the waypoint
  tutorial to include a meaningful safe/unsafe policy pair and a proof of the
  verification query. The current macro and reflexive positive test are
  introductory only.
- Document the distinction between generic field-dependent semantics and
  uniform finite accelerated checking. Keep experimental optimizations
  clearly marked and retain their negative results.
- Before packaging, make headline DyNetiKAT evidence portable, audit licensing
  and third-party redistribution, and add automated checks of assumptions
  for flagship theorems. Audit all saved benchmark evidence in CI.
- Once implementation stabilizes, provide short smoke, proof, audit and
  reproduction commands with measured runtimes, a claim-to-evidence index,
  and an independent clean-machine trial. Prepare versioned archival
  metadata and a reusable license after reviewing dependencies.
- Stop routine checker tuning unless profiling reveals a material bottleneck.
  Add a held-out network corpus before making broad workload claims.

The [CAV 2026 evaluation guidance](https://conferences.i-cav.org/2026/artifacts/)
emphasizes reusable installation, licensing and clear reproduction. The
[VerusBelt archive](https://zenodo.org/records/19080059) and
[Versioned E-Graphs archive](https://zenodo.org/records/18769553) are examples
of versioned research artifacts. Check the target year's criteria before
submission. No award is guaranteed.

The compiler simulation theorem covers tests, updates, union, sequence
and star on coherent encoded histories. The public checks initialize
memory from the singleton ingress and use `Full.regionCheck`. Their
correctness theorems establish source-level safety and equivalence.
These guarantees do not cover arbitrary pre-existing ingress histories.

## Verification status

- Source semantics, finite monitors, compilation, simulation, safety and
  equivalence theorems are implemented for finite uniform packet schemas.
- Package verification audits the assumptions of 16 temporal theorems.
- Standalone consumers compile the waypoint and temporal examples.
- The integration suite and frozen dup-free audit passed on the host.
- Native comparisons cover restricted one-field and two-field fragments.
  The optimized-rule counterexample remains open. Larger performance measurements remain open. The compiler
  enumerates finite packet and memory spaces.

## Native comparison plan

Prioritize comparisons with each extension's original implementation.
Keep native tools and their algorithms unchanged. Compare KATch only on
a separately identified fragment with a justified translation and matching
semantics. Report unsupported constructs, adapter changes, preprocessing,
checker time and verdicts separately.

- DyNetKAT uses the pinned DyNetiKAT v1.1 campaigns. Preserve the distinction
  between recovered historical backends and the original execution environment.
  Extend matched native comparisons only with reproducible backend provenance.
- StacKAT uses the pinned PLDI artifact. Start with its stack-free fragment,
  where `Local.check_correct` provides a correspondence to stack semantics.
  Stack-operation laws currently have individual proofs, so report those
  as correctness smoke tests until an executable comparable checker exists.
  Limit optimizations to the StacKAT paper and implementation design.
- Temporal NetKAT has a [restricted adapter](../benchmarks/temporal-native/README.md)
  for native forwarding rules and generated state. Agreement is empirical
  on the tested cases. Compilation and checker times measure different work.
- KATch comparisons for extensions require a proved or explicitly validated
  encoding of the supported fragment. Label these separately from native runs.

The [StacKAT three-way campaign](../benchmarks/stackat/README.md) covers
stack-free cases. The [scoped campaign](../benchmarks/stackat-scoped/README.md)
adds a verified well-bracketed field-save fragment and native comparisons.
General stack equivalence remains outside the checker. The
[DyNetKAT prefix campaign](../benchmarks/dynet-prefix/README.md) compares
the shared NetKAT checker on common-continuation prefixes.

The [adversarial Temporal diagnostics](../benchmarks/temporal-adversarial/README.md)
found disagreements beyond the curated campaigns. Investigate optimized
forwarding rules and source-to-native correspondence before expanding native
parity claims. Keep the proved Lean semantics and empirical adapter evidence
separate.

The [candidate native corrections](../benchmarks/temporal-adversarial/README.md#experimental-native-corrections)
resolve the original seven observations. The [review counterexample](TEMPORAL_CONFORMANCE.md#review-counterexample)
survives both changes. Keep them experimental. The upstream
IP-prefix self-test failure remains open.
