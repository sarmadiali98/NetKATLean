# StacKAT well-bracketed saves

`StacKAT.Scoped` adds a field-save scope to the stack-free language.
The scope pushes the field's entry value, runs its body and restores that
field by popping. Other fields retain their changes. Scopes can nest and
appear inside stars. The underlying StacKAT stack remains unbounded.

`Scoped.erase_correct` proves that erasing scopes into finite field tests
and assignments preserves the full StacKAT relation on arbitrary initial
and final stacks. `Scoped.check_correct` transfers the existing certified
NetKAT checker to this fragment. This is a structured fragment. Arbitrary
unbalanced pushes, pops and stack inspection remain outside its checker.

The corpus uses one field and three values. The native adapter expands
each scope into the field-indexed push and pop operations from the StacKAT
design. Both native operands are guarded on entry to the same finite domain.
The text adapter is tested on the corpus and has no separate Lean proof.
The independent finite relational oracle checks each expected verdict.

The two CPU 4 runs contain 12 cases and seven samples per case, with eight
warmups. Each has 84 matched observations. Native StacKAT computes witnesses
and order information, while Lean returns a Boolean. The timings therefore
include different work. Parsing and process startup are excluded. No KATch
comparison is made for stack operations.

See [Lean first](results-lean-first/summary.csv) and
[native first](results-native-first/summary.csv). Audit the observations
offline with `python3 benchmarks/stackat-scoped/audit.py --check-sources`.

## Reproduce

```sh
(cd lean && lake build stackat-scoped-bench)
python3 benchmarks/stackat-scoped/generate.py --check
python3 benchmarks/stackat-scoped/run.py output/scoped-lean-first \
  --artifact /path/to/stackatv1.html
python3 benchmarks/stackat-scoped/run.py output/scoped-native-first \
  --artifact /path/to/stackatv1.html --native-first
```

Obtain the pinned PLDI artifact as described in the
[StacKAT comparison guide](../stackat/README.md). The runner verifies its
SHA-256. Python 3, Node.js and `taskset` are required. Use new output
directories. No checker timeout is applied.
