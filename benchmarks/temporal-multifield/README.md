# Two-field Temporal NetKAT comparison

This separate corpus exercises histories containing source IP and port
fields. Each field has two values. The IP values are exact IPv4 /32
addresses, `10.0.0.1` and `10.0.0.2`. Cases cover cross-field previous
and ever predicates, unchanged writes, branching and iteration.

The native compiler consumes assignment followed by `dup` so its monitor
samples the new source head. The adapter interprets prioritized rules
over source, port and compiler state. It rejects non-/32 source rules.
The independent finite oracle checks successful execution from the specified
singleton ingress. The text and rule adapters are tested empirically.

The saved default and no-optimization runs use CPU 4, with one observation
per case. Native compilation includes process startup. Lean reports checker
time. These columns measure different tasks and do not establish speedups.
No time limit is imposed.
The [adversarial diagnostic](../temporal-adversarial/README.md) found
disagreements on additional unfiltered inputs.

## Reproduce

Build the pinned native compiler as described in the
[single-field guide](../temporal-native/README.md). Then run

```sh
(cd lean && lake build temporal-multifield-bench)
python3 benchmarks/temporal-multifield/generate.py --check
for mode in default no-opt; do
  python3 benchmarks/temporal-multifield/run.py "output/temporal-multi-$mode" \
    --native-source "$NATIVE" --native "$NATIVE/tkat.native" --native-mode "$mode"
done
python3 benchmarks/temporal-multifield/audit.py --check-sources
python3 -m unittest discover -s benchmarks/temporal-multifield -p 'test_*.py'
```

The native source must be clean and pinned to the revision in the
single-field guide. Output directories must be new.
