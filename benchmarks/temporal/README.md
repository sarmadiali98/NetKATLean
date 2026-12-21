# Temporal checker microbenchmarks

The initial corpus measures exact assertion checking on five small
policies. It covers current, previous and ever predicates, a missing
waypoint, and a two-field packet schema. These measurements include
translation and checking. They exclude process startup and input parsing.

From the repository root, run

```sh
(cd lean && lake build netkat-temporal-bench)
python3 benchmarks/temporal/run.py output/temporal-run --cpu 4 --samples 3
```

The runner validates verdicts and sample counts, pins execution to the
specified CPU and imposes no timeout. It writes raw observations, medians
and source and binary hashes to a new directory.

The [initial results](results/initial/summary.csv) were collected on an
Intel Core i5-8500 using CPU 4. The ever case took about 1.72 seconds and
the two-field previous case about 2.36 seconds at the median. The original exhaustive
packet and monitor-state dispatch limits scalability. These cases provide
no comparison against the native Temporal NetKAT compiler.

## Reference comparison status

The upstream source at revision
`829d1847c18d77f40501fe4d988eec6e7867c94d` was inspected. Its CLI compiles
policies to forwarding rules and exposes unit tests. It does not directly
return equivalence verdicts. A valid comparison needs an adapter that
accounts for its generated state fields and history recording convention.

Attempts to provision the OCaml toolchain through Docker stalled during
package or image downloads. No native comparison results are available.
The reference source and temporary build attempts were kept outside the
repository. Future work should pin a working toolchain, validate the
adapter against the source semantics, and report unsupported constructs.

## Field-only guard comparison

The active compiler now tests the monitor field directly. The original
enumerated guard compiler remains available in the benchmark for comparison.
Both modes use the same executable and validate the same verdicts.

```sh
(cd lean && lake build netkat-temporal-bench)
python3 benchmarks/temporal/run.py output/guard-enumerated --cpu 4 --samples 3 --mode enumerated
python3 benchmarks/temporal/run.py output/guard-field-only --cpu 4 --samples 3 --mode full-write
```

The [enumerated](results/guard-enumerated/summary.csv) and
[field-only](results/guard-field-only/summary.csv) runs show median
speedups of 2.22x to 4.78x across five cases. The update compiler still
enumerates packet and memory pairs. These small cases do not establish
performance on larger policies or parity with the native compiler.
`uniformGuardCode_simulates` proves the new compilation correct on
encoded histories, and the public checker correctness theorems remain in use.

## Sparse update comparison

The active compiler omits assignments to fields whose values already match.
It still dispatches on each packet and monitor pair. The theorem
`sparseUpdate_out` proves the update behavior on encoded histories, and
`sparseCode_simulates` covers whole policies.

```sh
python3 benchmarks/temporal/run.py output/full-write --cpu 4 --samples 3 --mode full-write
python3 benchmarks/temporal/run.py output/sparse --cpu 4 --samples 3 --mode field
```

The [first full-write run](results/update-full-write/summary.csv) and
[sparse run](results/update-sparse/summary.csv) show 1.02x to 1.17x median
speedups. The [repeated full-write](results/update-full-write-repeat/summary.csv)
and [sparse](results/update-sparse-repeat/summary.csv) runs show 1.01x to
1.19x. The largest consistent gain is on the two-field case. Smaller
differences may reflect measurement noise. All verdicts matched.

## Packet-independent updates

The compiler detects constant packet functions over the finite input schema.
For these updates it dispatches on monitor memory alone, avoiding a branch
for every packet and memory pair. Other functions use the sparse compiler.
`constantCandidate_sound`, `factoredUpdate_out` and
`factoredCode_simulates` establish the corresponding correctness results.

```sh
python3 benchmarks/temporal/run.py output/sparse --cpu 4 --samples 3 --mode sparse
python3 benchmarks/temporal/run.py output/factored --cpu 4 --samples 3 --mode field
```

The [sparse](results/update-sparse-baseline/summary.csv) and
[factored](results/update-factored/summary.csv) runs show 2.43x to 6.54x
median speedups. The [repeat](results/update-factored-repeat/summary.csv)
and its [baseline](results/update-sparse-baseline-repeat/summary.csv) show
2.49x to 7.18x. All five workloads use constant updates. These gains do
not establish a speedup for arbitrary packet functions. The constant
candidate search itself enumerates the finite packet schema.

## Held-out nonconstant updates

Seven additional cases exercise packet-dependent flips and swaps, nested
previous predicates, conjunction and iteration. These cases are separate from
the initial corpus. The two modes use the same binary and CPU 4, with three
samples per case and no timeout.

```sh
python3 benchmarks/temporal/run.py output/held-out-sparse --cpu 4 --samples 3 --stack-kib 65536 --suite held-out --mode sparse
python3 benchmarks/temporal/run.py output/held-out-factored --cpu 4 --samples 3 --stack-kib 65536 --suite held-out --mode field
```

The [sparse](results/held-out-sparse-64m/summary.csv) and
[factored](results/held-out-factored-64m/summary.csv) medians are within
3% of each other. All verdicts matched. The constant-update fast path
provides no expected benefit for these nonconstant functions.

**Stack limitation.** With the host's default 8 MiB stack, the conjunction
case aborted after two cases completed. The [diagnostic](results/held-out-default-stack-failure/failure.stderr)
and [partial output](results/held-out-default-stack-failure/partial.stdout)
are retained. With a 64 MiB stack, both modes completed. The conjunction
still took about 75 seconds per check. Raising the stack limit is a
reproduction setting for these measurements, not a general solution.
The cause needs further profiling before claiming larger-formula support.

### Stack overflow investigation

A debugger trace on the failing conjunction showed repeated calls to
`SPP.outputBuckets`. Its implementation now reverses the input and uses
a left fold. `outputBuckets_nil` and `outputBuckets_cons` prove the same
construction equations, including bucket order. The existing membership
proof remains valid. A 20,000-entry regression exercises the new builder.

The [stack-safe run](results/held-out-stack-safe/summary.csv) completed all
seven cases on CPU 4 with the default 8 MiB stack. It has one sample per
case, so it establishes completion and gives only an indicative timing.
The conjunction still took about 74 seconds. This shared helper also serves
dup-free checking, so earlier timing evidence describes the earlier build.
The frozen evidence remains unchanged.

```sh
(cd lean && lake build netkat-temporal-bench)
python3 benchmarks/temporal/run.py output/stack-safe --cpu 4 --samples 1 --suite held-out --mode field
```
