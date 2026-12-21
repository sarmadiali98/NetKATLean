# Scoped field saves

[ScopedSave.lean](ScopedSave.lean) imports the opt-in StacKAT interface.
It saves field 0, modifies fields 0 and 1, and restores field 0.
The result is equivalent to changing field 1 alone.

`Scoped.check_correct` relates the executable result to the StacKAT
relation on all initial and final stacks. The fragment permits nested
saves and stars. It excludes arbitrary unbalanced stack operations.

From the repository root, run

```sh
(cd lean && lake env lean ../packages/NetKATLean/examples/stackat/ScopedSave.lean)
(cd packages/NetKATLean && ./verify.sh consumer-test)
```

The consumer test builds this example in a separate Lake project.
See the [native comparison](../../../../benchmarks/stackat-scoped/README.md)
for the measured corpus and its limitations.
