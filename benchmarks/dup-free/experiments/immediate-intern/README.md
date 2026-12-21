# Skipping interning for immediate diagrams

The experiment bypassed the arena pool for leaf and pass diagrams.
The return type preserves exact structural equality. Lean built the
checker successfully.

Two paired CPU 4 runs used 56 frozen-hash inputs, three rounds and
three checks per process. All 2,016 verdicts matched.

| Median change | First run | Repeat |
|---|---:|---:|
| All cases | −0.78% | −0.06% |
| Flip | −1.81% | +0.70% |
| Increment | −0.10% | +1.66% |

The Flip gain did not hold. The experiment was rejected and the original
checker restored. The frozen artifact remains intact.

The patch and raw observations are included. The driver expects regenerated
frozen-hash inputs and baseline and candidate binaries in its argument
directory.
