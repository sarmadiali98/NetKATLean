# Packet-set comparison key filtering

The experiment skipped output keys already compared in the left row.
Lean proved the updated comparison correct through `sameOutputSet_iff`
and built the checker.

The CPU 4 paired test used 44 matching frozen input hashes, three
alternating rounds and three checks per process. All 792 verdicts matched.
The candidate improved 25 of 44 medians, with a 0.42% median reduction.
The largest slowdown was 9.6% on chain-16-eq. The flip subset showed no
consistent benefit.

The change was rejected. The patch and raw observations are archived
here. The frozen artifact was left intact. The driver uses the input
selection from the fingerprint experiment.
