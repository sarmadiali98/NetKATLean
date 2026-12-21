# Binary zero-product shortcuts

The experiment skipped a product and union when either factor was
structurally zero. Lean proved the shortcut and built the checker.

The CPU 4 paired test used 56 frozen-hash inputs, three alternating
rounds and three checks per process. All 1,008 verdicts matched.
Increment medians worsened by 1.9% across the 12 sampled cases.
The overall median worsened by 0.8%. The change was rejected.

The patch, driver and raw observations are archived here. Inputs were
regenerated with the frozen KATch revision. The frozen artifact remains
intact.
