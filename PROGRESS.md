# Continuation status

## Current handoff, December 21, 2026

Phase 1 T1 to T5 and Phase 2 I1 to I4 are complete within the documented
scope. **E1 through E3** and **A1 through A2** are complete within their documented scope. The next open task is **A3** in the [active checklist](docs/EXTENSION_ROADMAP.md#active-checklist).
Paper writing remains on hold. The repository is being renamed to NetKATLean
and documentation reviewed. Hosted CI is the independent build check. Preserve `tmp/`, frozen
dup-free evidence and historical suites.

- [2016 Temporal compiler bug and exact local fix](docs/TEMPORAL_RULE_BUG.md)
  traces the lost port drop through both optimization passes.
- [Temporal review](benchmarks/temporal-review/README.md) preserves the
  counterexample, source proof, native stage traces, isolated coverage
  experiment and paired replay. The native patch remains experimental.
- [Temporal scaling](benchmarks/temporal-scaling/README.md) records CPU 4
  measurements. The [shared guard theorem](packages/NetKATLean/NetKATLean/Temporal/SharedGuard.lean)
  preserves the source safety contract for explicit fixed guards.
- The [standalone Route project](packages/NetKATLean/examples/route/README.md)
  builds and runs from a fresh consumer directory. Its positive and
  negative cases distinguish trace equivalence from final packet equality.
- [Extension interfaces](docs/EXTENSION_INTERFACES.md) documents the
  supported proof patterns and limitations.

- [E1 evaluation](benchmarks/evaluation/README.md) completed the 20-case,
  14-case, eight-case network and 384-case dup-free replays on CPU 4.
  The full-history audit and frozen-protocol replay audit passed.
  Network cases are synthetic and were locked before execution.

- [E2 current DyNetiKAT conformance](benchmarks/dynet-evaluation/README.md)
  ran the current Lean frontend and live pinned native CLI sequentially
  on CPU 4 without timeouts. All 30 observations matched across seven
  inputs, including two violated properties. The all-properties case
  duplicates individual groups. This single pass establishes conformance
  evidence only, with no speedup claim. The native source hashes and
  input lock were checked. `lake build dynet-evaluation-bench` and
  `python3 -B benchmarks/dynet-evaluation/audit.py` passed. Existing
  Lean linter warnings remain. Next, E3 separates timing phases and
  qualifies comparisons across extension workloads.

- [A1 licensing review](docs/ARTIFACT_RELEASE_PLAN.md) records a
  versioned internal candidate, third-party notices and SHA-256 inventory.
  Project license approval and Temporal upstream redistribution rights
  remain open release blockers. No public archive has been released.
  `python3 -B scripts/artifact-inventory.py --check` verified 2,115
  files, including a clean staged copy without Git metadata. A modified
  copy was rejected. The frozen audit passed with 384 cases, 2,616
  measurements and 1,600 warmups.

- [E3 phase accounting](benchmarks/phase-evaluation/README.md) records
  48 Lean, 36 native StacKAT and 42 KATch diagnostic samples on CPU 4.
  The new probe separates native witness search, KATch cache clearing
  and Lean guard preparation, compilation and checking. The report
  qualifies unequal work and preserves the separate historical suites.
  The phase build, evidence audits, generated-source check and report
  regeneration passed. A corrupted ledger was rejected. The full
  `bash scripts/verify-release.sh all` also passed before the final
  runner-only CPU-affinity adjustment, which was followed by a fresh
  successful phase run and audits. The new phase target and audit were
  checked separately from the release script. Native guard evaluation
  remains part of checking or automaton construction. No Temporal
  speedup is claimed.

### Verification

- `./scripts/verify-release.sh all` passed on the host, including package
  proofs and consumers, integration tests, 47 Python tests, saved evidence
  audits and isolated package builds.
- A seeded Docker image rebuilt the Temporal targets from the filtered
  build context and passed the same release verification with networking
  disabled. A fresh network-disabled build could not install Debian
  packages and was stopped. The seeded result does not establish a fully
  uncached build.
- `python3 benchmarks/dup-free/audit_frozen.py` verified the unchanged
  384 cases, 2,616 measurements and 1,600 warmups.
- `benchmarks/temporal-review/build.py` rebuilt the three native variants
  from the clean pinned checkout and passed 12 focused coverage checks.
  The paired CPU 4 replay found zero oracle disagreements across 1,000
  saved draws and 192 new input-ingress pairs per variant and mode.
  The separate witness still distinguishes the two-change variant.
- `benchmarks/temporal-scaling/run.py` completed two final CPU 4 runs
  on the default stack. See the [ledgers](benchmarks/temporal-scaling/README.md)
  for time, width, syntax size and process RSS. Reachable states were not
  counted. The public shared-guard theorem is included in the axiom audit.
- `packages/NetKATLean/verify-route-consumer.py` built and ran the
  standalone project in a fresh directory using the existing dependency
  cache. A completely uncached installation was not tested.

Earlier entries are historical. The ordinary Temporal frontend still
collects occurrences and has no automatic equality test for predicates.
Native agreement on finite corpora does not prove upstream correctness.
The separate upstream IP-prefix self-test failure remains open.

## Worktree and release status

- The full-history release was pushed as `aa4e14b`. All four jobs in its
  Verify workflow passed. Fetch before checking the current remote state
  or preparing a push.
- The verified checker follow-up was pushed as `ced670e`. All four jobs
  in its Verify workflow passed. The keyed-visited composition profile
  and replay are local. Preserve the unrelated untracked `tmp/` material.
- The frozen dup-free release covers 384 cases and 2,616 timed observations.
  All verdicts matched. Its recorded Lean win count is 258. Keep this as
  the dup-free baseline. [Frozen release](benchmarks/dup-free/FROZEN.md)

## Implemented and verified

| Area | Current status and entry point |
|---|---|
| Dup-free NetKAT | Verified SPP checking with sparse field decision diagrams, memoization, repeated squaring and adaptive forward/backward reachability. `SPP.check` and `SPP.check_correct` in [Core/SPP.lean](packages/NetKATLean/NetKATLean/Core/SPP.lean). The native algebraic API used by DyNetKAT remains separate. |
| Full history semantics | `Full.Program`, `dup`, history denotation and algebra are exported by [NetKATLean.Full](packages/NetKATLean/NetKATLean/Full.lean). [Trace.lean](packages/NetKATLean/NetKATLean/Full/Trace.lean) relates histories to emitted snapshots and a final packet. |
| Full reference checker | `Full.check` and `Full.check_correct` in [Automaton.lean](packages/NetKATLean/NetKATLean/Full/Automaton.lean). Exact finite-state search with unbounded finite histories, including `dup*`. |
| Hybrid checker | `Full.symbolicCheck` uses SPPs for silent closure and materializes its boundary for concrete outer search. `Full.symbolicCheck_eq_check` and `Full.symbolicCheck_embed` prove agreement with the reference and with `SPP.check` on embedded dup-free policies. [Symbolic.lean](packages/NetKATLean/NetKATLean/Full/Symbolic.lean) |
| Symbolic outer checker | `Full.regionCheck` tries the single-SPP terminal-snapshot path first, including ingress-restricted closure for guarded silent stars in schemas with at most two fields. The region search chooses matrix or frontier closure per operand and checks final-packet agreement on each frontier before forcing successor partitions. `Full.regionCheck_eq_check` proves agreement with the reference. [Regions.lean](packages/NetKATLean/NetKATLean/Full/Regions.lean) |
| Latest full-history verification | The keyed-visited comparison recorded 700 expected verdicts over 20 cases and five engines. The [full regressions](packages/NetKATLean/test_full_netkat.lean) include guarded stars, revisited silent controls, mismatches before and after a snapshot, and mixed matrix/frontier closure. [Paired results](benchmarks/full/KEYED-VISITED.md) |

The latest run pinned logical CPU 4, warmed one KATch JVM with 150 checks
per case, and measured seven samples per engine and case with no timeout.
Against shared-control-edges in the same run, the cycle with its `dup`
removed improved from 0.517 ms to 0.491 ms. The new build had lower medians
on 12 of 20 cases, with a median candidate-to-baseline ratio of 98.5%. The
benchmark executable is `netkat-full-bench`, with modes
`reference`, `symbolic` and `regions`. [Full benchmark guide](benchmarks/full/README.md)

## Full-history release verification

The release review made the CI coverage explicit. The NetKATLean package
verification builds `NetKATLean.Full` and runs `test_full_netkat.lean`.
The standalone consumer separately checks the opt-in import and
`regionCheck_eq_check`. The integration image builds `netkat-full-bench`.

Host release verification passed for all packages and consumers, the
integration Lean regressions, 35 Python tests, and the isolated package
builds. The native full-history executable matches the recorded baseline
hash. All 20 workload hashes and all 700 recorded verdicts matched the
manifest, and the per-case medians matched the raw observations. The
frozen dup-free evidence audit also passed.

All four CI targets passed locally with Docker networking disabled. The
clean image build stalled while fetching Debian indexes. The offline
verification reused the existing locked KATLean and Python dependency
layers and rebuilt the remaining targets from the current worktree.

## Local follow-up release verification

The December 19 follow-up review covered the guarded-ingress, early
mismatch, shared-edge, and keyed-visited changes. The opt-in consumer
still resolves `Full.regionCheck_eq_check`. The full release script
passed on the host and in a network-disabled Docker integration image
rebuilt from the current source on the existing locked dependency
layers. Both runs passed the three package and consumer checks, all
15 integration Lean regression files, all 35 Python tests, and the
isolated package builds.

The evidence review regenerated all 20 input hashes, validated 4,760
suite verdicts and 1,008 targeted native verdicts, checked the medians,
and read 5,440 raw stacks. The frozen dup-free audit passed. The
follow-up remains local.

## Latest profile

The CPU 4 replay matched all 700 expected verdicts using the same
frontier-shared executable, saved adaptive executable, and warmed KATch
JVM. Both 16-step silent chains use the single-SPP terminal-snapshot path.
Five squarings of the full step relation account for 80 row joins per
chain before the result is restricted by the ingress test. In the
cycle with its `dup` removed, the largest sampled costs are residual-plan
construction and grouped silent exploration. The guarded-ingress change
addresses the chain bottleneck by reusing the certified `SPP.seqStar`
computation. Early mismatch detection reduces the cycle's three snapshot
partitions to zero and its six silent frontier queries to two in a
debugger run. [Baseline profile and raw stacks](benchmarks/full/SILENT-CHAIN-PROFILE.md) ·
[Cycle counters and comparison](benchmarks/full/EARLY-MISMATCH.md)

The follow-up CPU 4 profile found silent setup on 119 of 308 retained
checker stacks and silent frontier closure on 139 for the cycle without
`dup`. Final-packet comparison appeared on two. Both equivalent cycle
slowdowns reproduced in six paired native batches, with median paired
regressions of 6.4% and 4.2%. Star commutation was 4.3% slower by the
same measure. All three had identical closure, partition, and comparison
call counts in the two builds. [Follow-up profile and raw evidence](benchmarks/full/EARLY-MISMATCH-PROFILE.md)

Silent setup now shares labeled edges across instruction collection,
row compilation, and closure selection. Breakpoint runs on the cycle and
three equivalent cases recorded one extraction per prepared control
instead of three. The cycle without `dup` went from 33 setup calls to 11.
[Shared setup and paired results](benchmarks/full/SHARED-CONTROL-EDGES.md)

On the shared-edge binary, 150 of 301 retained stacks for the cycle
without `dup` were in silent frontier closure. Of those, successor
merging appeared on 43 and visited subtraction on 52. The equivalent
cycles had more merge than novelty samples, while star commutation had
more novelty than merge samples. The CPU 4 replay matched 560 verdicts
using the unchanged binary and warmed KATch.
[Frontier profile and raw evidence](benchmarks/full/SHARED-EDGES-FRONTIER-PROFILE.md)

On the keyed-visited binary, the cycle without `dup` made 32 silent
successor compositions and two final-restriction compositions.
Successor composition appeared on 41 of 305 checker stacks, and final
comparison appeared on one. Star commutation had 12 final-comparison
stacks, including 10 in diagonal construction. All 560 warmed-KATch
replay verdicts matched. [Composition profile and raw evidence](benchmarks/full/KEYED-VISITED-COMPOSITION-PROFILE.md)

Exact structural operand traces on CPU 4 found 10, 19, 31, and 26 repeat
compositions across an entire region check for the cycle without `dup`,
the two equivalent cycles, and star commutation, respectively. A memo
scoped to one silent closure would capture only the 12 within-closure
repeats on `e4` versus `e6`. A 16-entry least-recently-used simulation
captured all observed repeats within each check. [Reuse traces and counts](benchmarks/full/KEYED-VISITED-COMPOSITION-REUSE.md)

The local 16-entry composition LRU preserves `Full.regionCheck_eq_check`.
It improved seven of 20 paired case medians, with a 6.4% median slowdown.
The cycle without `dup` improved by 2.6%. Both equivalent cycles,
star commutation, and the 12-step `dup` comparison regressed. All 700
verdicts matched. Keyed-visited remains the performance baseline.
[Experiment and paired results](benchmarks/full/SILENT-COMPOSITION-LRU.md)

The fingerprint follow-up uses 16 direct-mapped slots and exact operand
equality on hits. Generated C from the first fingerprint build showed
that the LRU interface recomputed silent setup on plan misses. Explicit
prepared closures restored setup sharing. The corrected CPU 4 replay
preserved all 700 verdicts and improved 15 of 20 case medians against
keyed-visited, with a 3.5% median speedup. The cycle without `dup` was
flat and both equivalent cycles and star commutation improved.
[Fingerprint experiment and paired results](benchmarks/full/SILENT-COMPOSITION-FINGERPRINT.md)

A repeat with the same binaries improved 13 of 20 case medians and
was 1.5% faster at the median. Star commutation retained a 3.1% gain.
The equivalent cycles remained faster by 0.5% and 1.5%. All 700
verdicts matched. [Confirmation replay](benchmarks/full/SILENT-COMPOSITION-FINGERPRINT.md#confirmation-replay)

The separate extended full-history corpus adds four larger KATch
assertions, four history-erasure mutations, and six generated matrix
closure cases. The Lean path diagnostic confirmed both operands take
the matrix path on every matrix fixture. The CPU 4 baseline matched
all 392 timed verdicts. [Extended corpus and evidence](benchmarks/full/extended/README.md)

CPU 4 profiling of the extended corpus found matrix preparation on
283 of 301 and 307 of 309 retained stacks for the two 16-value matrix
cases. Snapshot partitioning accounted for 161 of 316 stacks on
`fuzz100k-214`, 276 of 315 on `fuzz100k-144`, and 230 of 317 on
`fuzz100k-209`. High-ratio erase-dup losses were dominated by silent
frontier grouping and successors. [Profile and evidence](benchmarks/full/extended/CPU4-LOSS-PROFILE.md)

Stable control indices replace structural successor-row lookups in
the matrix selector after its self-loop check. Lean proves equality
to the structural selector and preserves `Full.regionCheck_eq_check`.
The paired CPU 4 replay matched 490 verdicts. All six matrix cases
improved, with a 16.6% median reduction for those cases and 3.0% across
all 14. [Indexed selector replay](benchmarks/full/extended/CONTROL-INDICES.md)

The unchanged-binary confirmation replay improved all six matrix cases
again, with a 17.0% median reduction. The two 16-value cases were 21.2%
and 19.4% faster. Ten of 14 cases improved overall and all 490 verdicts
matched. [Confirmation replay](benchmarks/full/extended/CONTROL-INDICES.md#confirmation-replay)

The indexed selector was retained after review. Full local release
verification passed for all three packages and consumers, 15 Lean
integration files, 35 Python tests, and package independence. The
extended release replay matched all 490 verdicts and improved all six
matrix cases again. [Promotion review and release replay](benchmarks/full/extended/CONTROL-INDICES.md#promotion-review)

The snapshot partitioner skips subtraction when its intersection is
empty. Lean preserves the decoded partition and `Full.regionCheck_eq_check`.
The paired CPU 4 replay matched 490 verdicts. The four upstream
equivalences improved by 10.7–34.7% and the median case improved by
5.5%. [Disjoint partition results](benchmarks/full/extended/DISJOINT-PARTITION.md)

The partitioner also skips subtraction when its computed intersection
is exactly the incoming diagram. The Lean proof handles the covered
branch, and all 14 extended verdicts and the full-history regressions
passed. The paired CPU 4 replay against the disjoint-only build
matched all 490 verdicts and improved 12 of 14 case medians.
[Covered partition results](benchmarks/full/extended/COVERED-PARTITION.md)

Reusing the intersection as the subtraction operand preserved the
verdict in Lean and matched all 490 timed verdicts. The variant
slowed `fuzz100k-214` by 10.8%, so the checker retains the
covered-partition build. [Partition reuse experiment](benchmarks/full/extended/PARTITION-REUSE.md)

A fused snapshot split produced both certified halves in one recursive
SPP traversal. It matched all 490 timed verdicts but slowed all four
upstream equivalences, including 20.5% on `fuzz100k-144`. The active
checker remains covered-partition.
[Fused split experiment](benchmarks/full/extended/FUSED-PARTITION.md)

The lazy fused split retained the disjoint and covered checks and
matched all 490 verdicts. It still slowed all four upstream
equivalences, so the active checker remains covered-partition.
[Lazy split experiment](benchmarks/full/extended/LAZY-FUSED-PARTITION.md)

On covered-partition, a CPU 4 profile found 54, 18, and 37 repeated
intersections within partitions on `fuzz100k-144`, `fuzz100k-209`, and
`fuzz100k-214`, respectively. The next optimization to try is a bounded
exact intersection memo scoped to one snapshot partition.
[Profile and operand traces](benchmarks/full/extended/COVERED-PARTITION-PROFILE.md)

The per-partition intersection memo sped up `fuzz100k-144` and
`fuzz100k-209` by 56.1% and 21.5%, respectively, but slowed
`fuzz100k-214` by 18.6%. All 490 verdicts matched. The active checker
remains covered-partition.
[Intersection memo experiment](benchmarks/full/extended/INTERSECTION-MEMO.md)

The targeted `fuzz100k-214` profile found 37 intersection cache hits,
two occupied-slot collisions, and at most 12 distinct cached diagram
roots at sampled entries. The original slowdown did not reproduce
in fresh-process or repeated-process native timing batches. The
covered-partition build remains active.
[Memo regression follow-up](benchmarks/full/extended/INTERSECTION-MEMO-PROFILE.md)

The full CPU 4 confirmation replay retained the intersection memo.
It matched all 490 verdicts and improved 13 of 14 medians, including
14.5% on `fuzz100k-214`. The only slower median, `matrix-16-missing`,
did not reproduce in targeted batches.
[Confirmation and decision](benchmarks/full/extended/INTERSECTION-MEMO.md#confirmation-and-decision)

The CPU 4 remaining-loss profile with the intersection memo active found
matrix squaring and SPP multiplication dominant on both 16-value cases.
For `fuzz100k-214`, silent frontier, snapshot partition and outer
novelty work remain significant. The next experiment is to trace exact
matrix multiplication operands across rows and rounds before testing
a bounded composition memo. All 2,903 profile verdicts matched.
[Profile and proposed experiment](benchmarks/full/extended/REMAINING-LOSS-PROFILE.md)

The matrix product memo experiment proved equality to matrix power
and passed full-history regressions. The CPU 4 paired run matched all
490 verdicts, but reorder was flat, missing-write improved 4.2%, and
`fuzz100k-144` slowed 5.7%. The experiment was rejected and the original
binary hash restored. Next, investigate repeated visited unions in
the outer and silent novelty paths.
[Matrix experiment and evidence](benchmarks/full/extended/MATRIX-PRODUCT-MEMO.md)

The visited lookup memo passed Lean and all 490 paired verdicts but
slowed `fuzz100k-214` by 0.7% and `matrix-8-reorder` by 4.5%.
The original checker was restored. The trace identified 29 repeated
unequal operand pairs in silent insertion unions.
[Trace and experiment](benchmarks/full/extended/VISITED-LOOKUP-MEMO.md)

## Historical full-history follow-up

1. The fingerprint memo was retained after review of both paired runs.
   Local release verification passed for all three packages and their
   consumers, 15 Lean integration files, 35 Python tests, and package
   independence. Keep keyed-visited for performance comparisons.
2. Keep the benchmark claims scoped to direct equivalence. Projection
   and `forward` workloads would require explicit support and their own
   validation before inclusion.

No open semantic defect is recorded for the verified full equivalence
paths. Remaining work concerns release integration, benchmark coverage and
performance. No claim of full KATch query-language parity is established.


## StacKAT foundation

The opt-in `NetKATLean.StacKAT` entry point implements the core relational
semantics of Jacobs et al. (PLDI 2025). The star-free evaluator is proved
correct by `StacKAT.run_correct`. Stack-free expressions with star
reduce to NetKAT through `StacKAT.Local.toNet_correct`, and
`StacKAT.Local.check_correct` certifies the resulting checker.
Stack cancellation and star unfolding have Lean proofs. The package regression suite exercises stack rejection,
field updates and the semantic laws. General equivalence, canonicalization,
general native-tool timing comparisons and artifact packaging remain open. The evaluator
does not execute stars.

DyNetKAT already has a separate verified package and native parity evidence.
Keep performance experiments separate from correctness claims and preserve
the frozen dup-free evidence. Paper writing remains on hold.


## Direct packet projection prototype

`NetKATLean.Core.PacketProjection` now implements certified direct domain,
range, image and preimage operations. The prototype has regression coverage
and remains outside the active checker after expensive synthetic timings.
The Increment product and Flip compilation prototypes have no promoted changes. Earlier attempts and
their measured regressions remain archived in the experiment directory.


The singleton-row product prototype in
`NetKATLean.Core.SingletonProduct` avoids enumerating unrelated
intermediate columns. Lean certifies its product and structural
recognition. A paired checker experiment found mixed results and was
rejected. The original binary was restored.

The certified one-field compiler in `NetKATLean.Core.FieldProgram`
and direct projection prototype also remain opt-in. Synthetic timings
were slower than the existing operations.
[Local prototype measurements](benchmarks/dup-free/experiments/local-prototypes/README.md)
record both the microbenchmarks and the paired checker experiment.


The [StacKAT comparison](benchmarks/stackat/README.md) checks eight
stack-free cases and three proved stack laws against the pinned PLDI
artifact. All eleven verdicts matched. This is a correctness smoke test
without timing data or a general stack-equivalence checker.

## Extension development

The [extension roadmap](docs/EXTENSION_ROADMAP.md) records the proposed
language lineup and independent extension tutorial. DyNetKAT stays in scope.
Start Temporal NetKAT with a proved past-time monitor, then compile a
history-sensitive waypoint policy. StacKAT remains optional. Evaluate
quantitative extensions after the temporal work. Paper writing stays on hold.

The first temporal foundation is implemented in
`NetKATLean.Temporal`. Its since monitor is proved correct against an
inductive specification and connected to full NetKAT traces. The standalone
[waypoint tutorial](packages/NetKATLean/examples/waypoint/README.md)
passes the consumer build. Compositional predicates and verified policy
compilation remain open. The existing full checker is unchanged.

Temporal source semantics now lives in `Temporal.Formula` and
`Temporal.Policy`. Predicates include previous and since on nonempty
histories. Updates implicitly push the updated packet, including unchanged
updates. Boundary and unfolding lemmas are proved. The update function
abstracts field assignments; a schema-restricted translation is still open.
The earlier snapshot monitor is separate from this source semantics.
Next prove compositional monitor correctness and the policy translation.

Compositional predicate evaluation is now proved in
`Temporal.Monitor`. `runTable_correct` relates streaming evaluation of
atoms, negation, conjunction, previous and since to `Sat`. Tests cover
nested predicates and initial history. The functional truth table is a
specification of streaming state. A finite subformula representation and
policy compilation remain open.

`Temporal.Finite` implements a formula-indexed Boolean memory tree.
`memoryFintype` proves the state space finite and `runMemory_correct`
proves agreement with the source semantics for arbitrary input histories.
Nested formula regressions and the opt-in module build pass. The next
step is policy compilation with a proof of behavior after projecting away
the monitor state.

The compositional translation skeleton is implemented in
`Temporal.Compile`. `compile_correct` proves preservation for union,
sequence and unbounded finite iteration assuming correct primitive
translations. `Temporal.Primitives.fieldUpdate_correct` proves that
duplication before assignment implements the implicit history update.
Current-packet atom tests also have a correctness lemma. General temporal
tests still require instrumented packet state and a projection proof.
The opt-in build and temporal regressions pass.

`Temporal.Annotation` now annotates each history position with its
formula's finite memory. Projection, tracked update and tracked test
lemmas are proved. These establish the primitive correspondence on
coherent histories. A concrete augmented packet schema, full policy
simulation and safety checking remain open. The opt-in build and
temporal regressions pass.

The fixed-guard Temporal fragment now compiles to actual full NetKAT.
`CompilerSimulation.code_simulates` proves both directions on encoded
histories, including arbitrary target outputs and stars. `Uniform` packs
finite memory into an extra uniform field using a computable encoding.
`Safety.checkAt_correct` connects `Full.regionCheck` to absence of
source executions from a singleton initial history. Small executable
positive and negative checks pass. Multiple distinct guards remain open.

The multi-guard frontend is implemented. `Frontend.number_correct`
proves guard collection preserves source syntax. `Indexed.indexedCode_simulates`
and `Uniform.uniformCode_simulates` connect generated NetKAT to the
source on encoded histories. `Assertions.assertionCheck_correct` and
`Equivalence.equivalenceCheckAt_correct` certify the public checks.
`Global` adds finite ingress enumeration. Tests cover multiple guards,
equivalent and inequivalent policies, and singleton initialization.
The [temporal tutorial](packages/NetKATLean/examples/temporal/README.md)
has proved safe and unsafe waypoint examples. Reference comparison remains
open because OCaml and opam were unavailable. The package verification
and standalone consumer passed before the final global wrapper addition.

The temporal public theorem audit now rejects unexpected axioms in nine
flagship results. It runs in package verification. Host integration passed
35 Python tests and the Lean integration builds. The frozen audit verified
384 cases and 2,616 measurements. Standalone consumers, including the
temporal tutorial, passed. The temporal compiler is exact and currently
uses exhaustive finite dispatch, so performance on larger formulas remains
unmeasured. Upstream native comparison remains open.

The [temporal microbenchmarks](benchmarks/temporal/README.md) now record
15 CPU 4 observations across five cases, with validated verdicts and
provenance. The two-field previous case has a 2.36-second median.
Native reference compilation remains blocked by toolchain downloads.
The upstream CLI produces forwarding rules, so equivalence comparison
also needs a validated adapter.

Field-only temporal guard compilation is now active. The proof
`uniformGuardCode_simulates` covers arbitrary indexed policies, and
`uniformIndexed_simulates` connects it to the existing public checks.
The [paired CPU 4 results](benchmarks/temporal/README.md) show 2.22x to
4.78x median speedups across five cases with matching verdicts. The
enumerated guard mode remains available in the benchmark. Updates still
enumerate packet and monitor pairs, making update dispatch the next
candidate for investigation. Native comparison remains open.

Sparse temporal updates now omit unchanged field assignments.
`sparseCode_simulates` preserves source behavior, and the public checker
correctness theorems remain unchanged. Two paired CPU 4 runs show modest
improvements, largest on the two-field case at 1.17x and 1.19x.
The [raw evidence](benchmarks/temporal/README.md) retains both runs.
Packet and monitor enumeration remains the next scalability bottleneck.

Packet-independent temporal updates now dispatch on monitor state alone.
`factoredCode_simulates` proves preservation for arbitrary updates, with
the sparse implementation as fallback. Two paired CPU 4 runs show
2.43x to 7.18x median speedups on the five constant-update workloads.
The [benchmark evidence](benchmarks/temporal/README.md) records the limits.
Next measure nonconstant updates and larger formulas on held-out cases,
then resolve native reference comparison feasibility before packaging.

The [held-out temporal suite](benchmarks/temporal/README.md) now covers
nonconstant updates, nested formulas and loops. Seven cases passed in both
modes with a 64 MiB stack. The default 8 MiB stack overflowed on the
conjunction case, which took about 75 seconds with the larger stack.
A balanced dispatch experiment did not remove the overflow and was
discarded. Next profile the conjunction's generated predicates and checker
stack usage before extending scalability claims. Native comparison remains
open.

The conjunction overflow was traced with GDB to recursive
`SPP.outputBuckets`. The reverse-and-fold implementation preserves its
construction equations and bucket order. The [stack-safe run](benchmarks/temporal/README.md)
completed all seven cases with the default stack, including conjunction
at about 74 seconds. The 20,000-entry regression and full release
verification passed. Further work should profile the conjunction's
remaining checker cost. Earlier benchmark timings predate this shared
helper change.

The [StacKAT native timing comparison](benchmarks/stackat/README.md)
now covers 14 stack-free pairs with the pinned PLDI artifact. Both engine
orders ran on CPU 4, with 420 paired observations matching the expected
verdicts. General stack checking and KATch translation remain outside this
comparison. The native procedure computes witnesses, which limits timing
comparability. The DyNetiKAT native campaign remains documented separately.

The [StacKAT three-way campaign](benchmarks/stackat/README.md) compares
Lean, native StacKAT and KATch on 14 initial and 30 held-out stack-free
pairs. All 660 observations match the finite oracle. The guarded integer
embedding is proved in `StacKAT.Local.guardedInt_check_correct`. An offline
audit checks the saved inputs, results and source hashes. Native stack
equivalence remains outside this comparison.

The opt-in `DyNetKATLean.PacketPrefixCheck` module proves that the NetKAT
prefix checker decides bisimilarity of two prefixes with a common DyNetKAT
continuation. This does not decide arbitrary communicating processes.
The module and its regressions are included in package verification.

The [prefix campaign](benchmarks/dynet-prefix/README.md) now records
180 matched Lean and KATch observations on 12 multi-field cases.
It measures the shared NetKAT checker, with the common-continuation
theorem providing the DyNetKAT connection.

The [three-way StacKAT campaign](benchmarks/stackat/README.md) records
660 matched observations across 14 initial and 30 held-out stack-free
pairs. The new `StacKAT.Scoped` fragment supports nested field saves
and restores. Its erasure and checker correctness theorems cover
arbitrary initial stacks. The [scoped campaign](benchmarks/stackat-scoped/README.md)
matched 168 observations across two engine orders. General stack
equivalence remains outside the checker.

The [native Temporal campaign](benchmarks/temporal-native/README.md)
matches 18 initial and 24 held-out cases in both compiler modes.
The adapter renders updates as assignments followed by duplication and checks native
automaton and forwarding-rule results against the finite source oracle
and Lean. The native upstream self-test reports an IP-prefix FDD failure
despite exiting zero. This remains unresolved outside the tested fragment.
The timing columns measure different tasks and cannot support speedups.

The standalone [route tutorial](packages/NetKATLean/examples/route/README.md)
defines independent trace semantics and proves both translation directions
and the checker contract. Package consumers exercise it. Release checks
and CI audit the saved evidence. Paper writing remains on hold.

The [two-field Temporal campaign](benchmarks/temporal-multifield/README.md)
adds source-IP and port histories. Twelve cases match the finite oracle,
Lean and the native compiled rules in both compiler modes. Its native
adapter supports exact IPv4 addresses only.

The [portable DyNetiKAT Campaign D ledger](benchmarks/dynetkat-native/README.md)
preserves the original manifest and 300 blocks. Its audit reproduces the
historical 215.67× end-to-end and 1,635.54× checking geometric means.
The original raw logs remain external, and their hashes can be verified
when the archive is available. The package independence check now also
builds the opt-in extension modules. Public extension assumptions are
audited by `scripts/audit-extensions-axioms.py`.

The [adversarial Temporal diagnostics](benchmarks/temporal-adversarial/README.md)
record seven disagreements across 400 mode-specific observations. Five
minimized cases agree between Lean and the source oracle. Native optimized
rules and source-to-native correspondence need further investigation before
claiming broad native parity. CI audits the recorded discrepancies.

The minimized edge results and all 400 adversarial observations were
reproduced byte for byte on CPU 4. The rule-stage probe isolates the
negated-port discrepancy to the first native rule optimization stage.
Host release verification and the seeded offline container verification
passed before the diagnostic was added. The diagnostic audit and focused
Lean regressions passed separately afterward. A clean container build
was interrupted during dependency installation because of network
throttling. No fresh-image success is claimed.

The [experimental native corrections](benchmarks/temporal-adversarial/README.md#experimental-native-corrections)
isolate the history discrepancy to early pruning in the `last`
automaton and the negated-test discrepancy to removal of packet-only
rules. Retaining temporal alternatives and packet-only rules resolves
all seven recorded disagreements. A fresh 1,000-case holdout matches
the source oracle in 2,000 mode observations. The patches apply only
to disposable upstream copies and remain empirical. The separate
upstream IP-prefix self-test failure persists.

The host `./scripts/verify-release.sh all` passed again after the
experimental corrections, including all three standalone consumers and
47 Python tests. The new experiment and holdout audits also passed.

The locked Docker integration build completed with cached base/toolchain
layers and freshly fetched package dependencies. Its release verification
passed with `--network none`, including all standalone consumers. The build
used host networking for dependency acquisition after the default network
stalled. This was not a fully uncached build.

The [A2 clean-build report](docs/A2_CLEAN_BUILD.md) records a successful
uncached local Docker build, exported image and network-disabled release
verification. [Hosted CI](https://github.com/sarmadiali98/NetKATLean/actions/runs/50837762766)
passed the independent uncached integration build and offline verification.
The locally exported archive has not been tested on a second machine.

[Documentation review](docs/DOCUMENTATION_REVIEW.md) tracks the review scope,
known limitations and the remaining independent review.

The repository was renamed to NetKATLean. The [documentation review](docs/DOCUMENTATION_REVIEW.md) records automated checks and open manual review questions. Paper writing remains on hold.
