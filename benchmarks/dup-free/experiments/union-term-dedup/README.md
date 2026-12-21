# Union-term deduplication

The experiment removed syntactically duplicate union terms before
compilation. Lean built the checker with the updated proof.

On 56 frozen-hash inputs, the CPU 4 paired run matched all 1,008
verdicts. Median time increased 4.97% overall and 2.52% for Flip.
The Cogentco topology cases slowed by over 40%. The experiment was
rejected and the baseline restored.

The patch, driver and raw observations are archived here. The frozen
artifact remains intact.
