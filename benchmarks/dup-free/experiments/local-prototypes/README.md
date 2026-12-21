# Local projection and compilation experiments

The opt-in Lean prototypes certify direct packet projection, singleton-row
composition, and compilation of one-field programs. The production checker
remains on the previous implementation.

The microbenchmark runs with
`taskset -c 4 lean/.lake/build/bin/netkat-field-program-bench 300`
after `cd lean && lake build netkat-field-program-bench`. The CSV columns
are case, round, candidate flag and elapsed nanoseconds. Each measurement
has 300 iterations, with three alternating rounds and a short warmup.
These synthetic measurements isolate operations and cannot establish
whole-checker performance.

| Operation | Median candidate change |
|---|---:|
| Field compilation, 36 fields | +4.0% |
| Field compilation, 38 fields | +5.5% |
| Field compilation, 43 fields | +21.8% |
| Image, 1 to 4 fields | +1,700% to +1,761,657% |
| Singleton product, 8 to 32 fields | −33.7% to −39.8% |
| Singleton product, 1 field | +47.8% |

The direct projection enumerates field branches and becomes expensive with
dimension. The field compiler and projection remain experimental.

The [singleton dispatch patch](singleton-dispatch.patch) was also tested
inside the actual checker. [Paired observations](paired.csv) cover three
alternating rounds of three checks for each engine on CPU 4. All verdicts
matched the frozen lock.

| Case | Median candidate change |
|---|---:|
| inc-32 | +0.1% |
| inc-37 | +1.6% |
| inc-55 | −1.0% |
| flip-36 | +4.4% |
| flip-38 | +0.7% |
| flip-43 | −8.5% |

The candidate was rejected because the Increment gains did not hold and
some Flip cases slowed. The restored checker binary has SHA-256
`66fdaf716eecf72197a19f885c054616c336e7c19761c2bf206bb1478c88f556`.

To reproduce the paired run, build the baseline `netkat-spp-bench`,
save its binary, apply the dispatch patch with the standalone duplicate
definitions removed, and rebuild the candidate. Run `paired.py` with
the input directory, both binary paths, output path and
`--cases inc-32 inc-37 inc-55 flip-36 flip-38 flip-43`. Inputs must match
the frozen corpus hashes. No check timeout is imposed.
