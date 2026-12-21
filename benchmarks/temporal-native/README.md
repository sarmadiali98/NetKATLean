# Temporal NetKAT native comparison

This campaign compares singleton-ingress **existence of a successful
execution** for a restricted past-time fragment. It uses one three-valued
port field, writes, tests, choice, sequence, star, previous and ever.
It does not establish general equivalence of the native compiler and Lean.
The separate [adversarial diagnostic](../temporal-adversarial/README.md)
found disagreements outside the curated corpus.
Lean's source semantics and compilation theorems are documented in
[Temporal conformance](../../docs/TEMPORAL_CONFORMANCE.md).

| Corpus | Cases | Default | No optimization |
|---|---:|---:|---:|
| Initial | 18 | 18 matched | 18 matched |
| Held out, fixed seed | 24 | 24 matched | 24 matched |

Each verdict is checked against an independent finite source interpreter,
the Lean checker, the native instrumented automaton and the native compiler's
prioritized rules. The native probe uses upstream automaton code in a
disposable checkout with its interface omitted to expose the representation.
The rules adapter supports only port and state matches and assignments. It
starts at upstream's initial state 1 and follows first-match rules to the
reserved output marker. It rejects other rule syntax.

The native monitor samples at `dup`. Consequently a source field update is
rendered as assignment followed by `dup`, so the new packet is sampled
while the previous sample remains available. The comparison appends an
output marker. For history-free inputs it also inserts a `dup` to exercise
the native automaton compiler path. These transformations preserve the
success question on the tested fragment by empirical agreement. No formal
proof of the native text adapter is claimed.

The [default initial](results-initial-default-cpu4/summary.csv),
[default held-out](results-held-out-default-cpu4/summary.csv) and corresponding
no-optimization directories retain the input, generated rules, compiler
output and probe verdict in `native.jsonl`. Each run uses CPU 4 and one
observation per case. Native time includes process startup and compilation.
Lean time is checker-only. These measurements cannot support a speedup
claim. No timeout is imposed.

The upstream `-test` command exited zero but printed an FDD prefix test
failure. Its [output](upstream-self-test.txt) is retained. That test uses
IP prefixes, outside this port-only corpus. The discrepancy remains open
and the native test suite must not be described as fully passing.

## Reproduce

Install OCaml, `ocamlbuild`, `ocamlfind` and `ppx_deriving` using the
upstream instructions. The recorded build used OCaml 4.13.1. Use an external
checkout and choose new output directories.

```sh
ROOT="$(pwd)"
NATIVE=/path/to/Temporal-NetKAT
git clone https://github.com/rabeckett/Temporal-NetKAT.git "$NATIVE"
git -C "$NATIVE" checkout --detach 829d1847c18d77f40501fe4d988eec6e7867c94d
(cd "$NATIVE" && make)
python3 benchmarks/temporal-native/build_probe.py "$NATIVE" /path/to/native-probe
(cd lean && lake build temporal-native-bench temporal-native-heldout-bench)
for suite in initial held-out; do
  for mode in default no-opt; do
    python3 benchmarks/temporal-native/run.py "output/temporal-$suite-$mode" \
      --native-source "$NATIVE" --native "$NATIVE/tkat.native" \
      --probe /path/to/native-probe --suite "$suite" --native-mode "$mode"
  done
done
```

The runner exits nonzero after saving evidence if a native verdict disagrees.
To verify the checked-in evidence without native tools, run
`python3 benchmarks/temporal-native/audit.py --check-sources` and
`python3 -m unittest discover -s benchmarks/temporal-native -p 'test_*.py'`.
