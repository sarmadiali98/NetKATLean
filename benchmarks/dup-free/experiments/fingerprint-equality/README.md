# Fingerprint equality prefilter

The experiment checked structural fingerprints before exact structural
equality in `SPP.same`. Lean proved the prefilter equivalent to the
original structural test and preserved `same_iff`. Fingerprints alone
cannot establish semantic equality.

The CPU 4 paired test used 44 inputs matching the frozen input hashes,
three alternating rounds and three checks per process. All verdicts
matched. The median candidate/baseline ratio was 0.9975, with 24 of 44
cases faster. The largest slowdown was 8.4%. This did not justify
retaining the change. The original source and executable hash were
restored.

The sample contains 32 custom cases and 12 flip cases. No increment
inputs from the available KATch checkout matched the frozen hashes.
The frozen artifact remains intact.

The patch, raw observations, input hashes and benchmark driver are
included for review. The driver expects regenerated inputs and saved
baseline and candidate binaries in its argument directory. It uses
the frozen corpus lock to select matching cases.
