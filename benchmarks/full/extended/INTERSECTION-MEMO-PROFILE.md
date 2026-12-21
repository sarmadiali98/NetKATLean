# CPU 4 follow-up on the fuzz100k-214 intersection memo

The original 14-case replay recorded a slowdown from 13.263 ms to
15.730 ms. Targeted paired measurements with those same executable
hashes did not reproduce it. The memo was faster in all seven
batches of fresh processes, with a 16.7% median paired reduction.
It was also faster in all seven repeated-process batches, with a
15.4% median paired reduction.

| Diagnostic | Covered partition | Intersection memo |
|---|---:|---:|
| Uncached intersections | 71 | 34 |
| Subtractions | 12 | 12 |
| Snapshot partition stacks | 124 / 318 | 86 / 318 |
| Partition stacks in `regionCombine` | 120 | 77 |
| Fresh-process median peak RSS | 82,608 KiB | 82,380 KiB |

The covered trace records exact structural operand IDs and mixed
fingerprints. Replaying its requests into 16 direct-mapped slots
gives 37 hits, 32 empty-slot misses, and two occupied-slot misses
with different fingerprints. No occupied-slot miss had an equal
fingerprint with unequal operands. The predicted misses match the
memo binary's 34 actual intersection calls by partition and tag
in order.

At 29 recursive entries to the memoized traversal, the largest
observed cache held six entries, six distinct result roots,
and 12 distinct roots across operands and results. These are counts
of direct references into diagrams. Their reachable heap size and
lifetime were not measured. Process peak RSS was similar, with
overlapping ranges. The evidence shows reuse and little collision
pressure. It does not identify a retention penalty or explain the
earlier suite-level slowdown.

Both binaries and the input matched their archived hashes. GDB
sampled 320 stacks per build with the inferior pinned to CPU 4.
Separate probes recorded operands and cache contents. The native
timing batches alternated build order and ran on CPU 4 without GDB
or KATch. Each fresh batch used seven checks per build. Each
repeated batch used 32 checks per build and excluded the first
two from its median. All 1,948 verdicts matched across profiling
and timing.

Covered-partition remains the active checker.

[Probe and raw evidence](results/cpu4-intersection-memo-profile/) ·
[Fresh-process timings](results/cpu4-intersection-memo-profile/fresh.csv) ·
[Repeated-process timings](results/cpu4-intersection-memo-profile/paired.csv) ·
[Manifest](results/cpu4-intersection-memo-profile/manifest.json)
