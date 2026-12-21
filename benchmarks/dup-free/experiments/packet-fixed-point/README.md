# Packet-set fixed point shortcut

The experiment compared the current reachable set with its image before
forming their union. Equality permits immediate fixed-point termination.
Lean proved the shortcut and built the checker.

The CPU 4 paired 56-case sample matched all 1,008 verdicts. Median time
increased 0.48%, and the geometric mean increased 0.98%. The experiment
was rejected. The patch and observations are retained here.
