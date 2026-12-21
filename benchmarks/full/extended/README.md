# Extended full-history benchmark corpus

This 14-case corpus adds larger history-sensitive direct equivalence
queries and explicit matrix closure coverage. It has its own corpus
lock, runner, input fixtures, and results. The [CPU 4 loss profile](CPU4-LOSS-PROFILE.md)
locates the main costs on seven of these cases. The [indexed selector replay](CONTROL-INDICES.md)
measures the matrix setup change against this saved baseline.

- Four equivalences come from the pinned KATch generated regression
  suite `nkpl/tests/fuzz100k.nkpl`, lines 144, 199, 209, and 214.
  They use two fields, five or seven values per field, and up to 47
  postfix tokens per operand before the input guard. Four paired
  mutations compare the original left operand with its `dup`-erased
  form. All four mutations are inequivalent, demonstrating that
  snapshots are observable in each selected workload.
- Six generated cases exercise matrix closure. The left operand is
  the star of a union of writes and `dup`, with 4, 8, or 16 possible
  writes. One comparison reorders the union and the other deletes
  one write. Reordering preserves the relation. Deletion prevents
  reaching the removed value from a different initial packet.
  The Lean benchmark's `paths` mode checked the same guarded inputs
  used for timing. All six pairs bypass the terminal shortcut and
  select matrix closure on both operands.

The upstream cases are curated from the KATch generated suite. The
runner translates the direct expressions using KATch's precedence,
renames fields in lexicographic order, and uses a finite domain that
contains the named constants and unnamed values. A guard restricts
both engines to that domain. Results cover these direct equivalence
queries. Projection and `forward` stay outside this corpus.

[Corpus lock](corpus.json) · [Upstream source at the pinned revision](https://github.com/julesjacobs/KATch/blob/1af6d337bd45d3d95a32efd89b32fbdd76ee7efa/nkpl/tests/fuzz100k.nkpl)

## Reproduce

Use the [existing full-history setup](../README.md) to build the pinned
KATch checkout. Run these commands from the repository root with a new
results directory.

```sh
(cd lean && lake build netkat-full-bench)
python3 benchmarks/full/extended/run_extended.py /path/to/KATch /path/to/results --cpu 4
python3 benchmarks/full/extended/audit.py /path/to/results \
  --binary lean/.lake/build/bin/netkat-full-bench
```

The audit checks the lock, input hashes, verdicts, sample counts, and
medians. With `--binary`, it also runs Lean's path diagnostic and
records the selected paths. The archived results can be audited
without rebuilding by passing `benchmarks/full/extended/results/cpu4`
and omitting `--binary`.

## CPU 4 baseline

The run used one persistent KATch JVM, 150 warmup calls per case,
seven samples per case and engine, and no timeout. The four engines
agreed on all 392 recorded verdicts. The region checker took
3.35–15.96 ms on the four original upstream cases, versus
2.16–6.84 ms for warmed KATch. On the six matrix cases, it took
0.51–8.01 ms, versus 0.09–1.11 ms for warmed KATch. KATch had the
lower median on every case in this run.

[Summary](results/cpu4/summary.csv) · [Raw observations](results/cpu4/observations.csv) ·
[Paths](results/cpu4/paths.csv) · [Manifest](results/cpu4/manifest.json)
