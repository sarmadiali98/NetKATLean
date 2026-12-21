# Temporal differential diagnostics

The [200-case seeded corpus](results-cpu4/manifest.json) was generated
without filtering on verdict. It exercises source-IP and port histories
in both native compiler modes. The [raw observations](results-cpu4/observations.jsonl)
contain 400 runs and seven disagreements across five cases.

Three default-mode cases disagree only in the compiled-rule result.
For example, the native optimized rules for
`-(pt=1);dup;pt<-accept` accept ingress port 1. The unoptimized rules
and the instrumented automaton reject it. Two cases disagree in both
modes at the automaton level as well. Their source-to-native correspondence
remains unresolved.

The [minimized edges](edge-results/edges.json) include five examples
checked by Lean, the finite source oracle, the native automaton and the
compiled rules. Lean agrees with the oracle on all five. Two repeated
update and previous-history examples disagree with the native automaton
in both modes. Three negated current tests disagree with the optimized
rules only. The native adapter and probe remain outside the Lean proof
boundary. These observations warrant further investigation before making
general native parity claims.

For the negated-port example, the [rule-stage probe](edge-results/negated-port-rule-stages.txt)
isolates the loss to the first rule optimization stage. The raw rules
reject port 1, while both optimized rule sets accept it. The upstream
`remove_without_state` pass removes the port-only drop rule before
`fall_through_elim` removes the now-redundant guarded acceptance rule.
This observation concerns the pinned revision and this example.

The original campaigns use the unmodified native compiler. The probe exposes the upstream
automaton representation by omitting its interface in a disposable
checkout. See the [native guide](../temporal-native/README.md) for the
pinned revision and OCaml prerequisites. No time limits are applied.
These diagnostics make no performance claims.

## Verify and reproduce

```sh
python3 benchmarks/temporal-adversarial/audit.py
python3 benchmarks/temporal-adversarial/build_probe.py "$NATIVE" /path/to/multi-probe
python3 benchmarks/temporal-adversarial/build_probe.py "$NATIVE" /path/to/rules-probe --rules
/path/to/rules-probe benchmarks/temporal-adversarial/negated-port.tkat
python3 benchmarks/temporal-adversarial/collect.py output/temporal-diagnostic \
  --native-source "$NATIVE" --native "$NATIVE/tkat.native" --probe /path/to/multi-probe
python3 benchmarks/temporal-adversarial/edges.py output/temporal-edges \
  --native-source "$NATIVE" --native "$NATIVE/tkat.native" --probe /path/to/multi-probe
```

The collector exits with status 1 when disagreements are found, after
writing the complete evidence. The offline audit checks the recorded
disagreements and their inputs. A passing audit does not mean native parity.

## Experimental native corrections

The two [candidate patches](experimental-cpu4/pruning-and-rules.patch) are
applied only to disposable copies of the pinned upstream source.
For `last`, the original automaton discards continuing alternatives when
an accepting transition exists. Retaining those alternatives allows a
later packet to determine the previous-state predicate. For forwarding
rules, retaining packet-only rules preserves the priority of drop guards.

| Variant | Original observations | Mismatches |
|---|---:|---:|
| Unmodified | 400 | 7 |
| Retain temporal alternatives | 400 | 3 |
| Both changes | 400 | 0 |

The [fresh holdout](holdout-cpu4/manifest.json) contains 1,000 cases in
both modes, with zero mismatches against the finite Python source oracle.
The [raw results](holdout-cpu4/observations.jsonl) retain the compiled rules.
The [paired results](experimental-cpu4/manifest.json) retain both variants.
These experiments do not prove upstream correctness or establish general
Temporal parity. The upstream IP-prefix self-test still reports its
separate failure. The Lean checker and its proofs are unchanged.

```sh
python3 benchmarks/temporal-adversarial/audit_experiment.py
python3 benchmarks/temporal-adversarial/experiment.py "$NATIVE" output/native-experiment
python3 benchmarks/temporal-adversarial/holdout.py "$NATIVE" output/native-holdout
```

The experiment and holdout require the same OCaml tools as the native
guide. The holdout applies the checked-in candidate patch. Both use CPU 4
by default and impose no checker timeout. The offline audit checks the
saved rules against the source oracle.
