# Remaining snapshot partition costs

The covered-partition executable matched the archived executable and
input hashes. GDB sampled 320 stacks per case on CPU 4. A separate
breakpoint pass recorded exact structural SPP operand IDs using the
linked Lean equality procedure. All 3,253 verdicts matched. These are
diagnostic counts.

| Case | Partition / checker stacks | Stacks in recursive sparse build | Intersections | Subtractions | Repeat intersections within one partition |
|---|---:|---:|---:|---:|---:|
| `fuzz100k-144` | 243 / 317 | 233 | 63 | 3 | 54 |
| `fuzz100k-209` | 194 / 314 | 176 | 32 | 5 | 18 |
| `fuzz100k-214` | 122 / 316 | 110 | 71 | 12 | 37 |

The repeat counts exclude the first occurrence of each ordered pair in
each snapshot partition. Excluding intersections whose two operands are
equal leaves 38, 12, and 37 repeats, respectively. No subtraction
repeated within a partition. Allocation, reference-count cleanup, and
row comparisons appeared in sampled stacks under the recursive builder.

The next optimization to try is a small per-partition intersection memo.
Use the operand fingerprints for lookup and require exact equality before
reusing a result. The ordered traces show that a simulated 16-entry LRU
starting empty at each partition could capture all the repeat intersections
in the table. These counts establish reuse opportunities. The cost of
memo lookup and retention still needs measurement.

The stack sampler is
[the existing GDB script](../results/frontier-shared-profile/sample.gdb.py).
Run it on the archived covered-partition postfix inputs in table order
with 1,050, 1,450, and 750 checks. Use the same input paths for the
[operand probe](results/cpu4-covered-profile/trace-partition.gdb.py), and
set `DYNETKAT_PROFILE_OPERANDS` to a new JSON path. Both scripts pin
the inferior to CPU 4.

[Counts](results/cpu4-covered-profile/summary.csv) ·
[Manifest](results/cpu4-covered-profile/manifest.json) ·
[Raw stacks and operand traces](results/cpu4-covered-profile/)
