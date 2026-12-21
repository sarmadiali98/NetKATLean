# Uniform row smart constructor

The experiment detected uniform input rows and constructed a constant
sparse node directly. Lean verified the constructor's evaluation
property and built the checker.

The paired CPU 4 test used the same 44 frozen-hash inputs as the
fingerprint experiment, three alternating rounds and three checks per
process. All verdicts matched. The candidate improved 21 of 44 medians.
The median candidate/baseline ratio was 1.0006 and the geometric mean
was 1.0043. The worst slowdown was 10.5% on flip-23.

The change was rejected. The patch and raw observations are archived
here. The frozen artifact was left intact. The driver uses the input
selection from the fingerprint experiment.
