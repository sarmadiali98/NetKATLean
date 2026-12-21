# CPU 4 profile of extended full-history losses

Matrix preparation dominates the two 16-value cases. Snapshot
partitioning dominates the three slowest upstream equivalences by
absolute gap. The two high-ratio history-erasure cases spend most of
their sampled work in silent frontier closure.

The table covers the five largest absolute gaps and the two other
largest ratios. Timings are archived checker medians from the
[extended baseline](results/cpu4/summary.csv). Profile counts are
from the same Lean executable in separate debugger runs.

| Case | Lean (ms) | Warmed KATch (ms) | Gap (ms) | Lean / KATch |
|---|---:|---:|---:|---:|
| `matrix-16-reorder` | 8.007 | 0.839 | 7.168 | 9.55× |
| `matrix-16-missing` | 7.265 | 1.107 | 6.158 | 6.56× |
| `fuzz100k-214` | 15.960 | 6.844 | 9.116 | 2.33× |
| `fuzz100k-144` | 14.124 | 3.507 | 10.618 | 4.03× |
| `fuzz100k-209` | 8.622 | 2.155 | 6.468 | 4.00× |
| `fuzz100k-199-erase-dup` | 1.045 | 0.113 | 0.933 | 9.27× |
| `fuzz100k-144-erase-dup` | 1.082 | 0.121 | 0.961 | 8.92× |

## Matrix closure

| Case | Region-control stacks | Selector | Initial matrix | Squaring | Other preparation |
|---|---:|---:|---:|---:|---:|
| Reorder | 301 | 76 | 50 | 134 | 23 |
| Missing write | 309 | 72 | 60 | 156 | 19 |

The selector spent 74 of 76 and 65 of 72 of its samples in structural
expression equality, respectively. Breakpoints in the map called by
the compiled squaring loop recorded four squarings per check across
both operands. Each check made 16 SPP compositions in those squarings,
with 72 row joins on reorder and 74 on missing write.

The missing-write case rejected on its first final-packet obligation,
with zero snapshot partitions. It still prepared and squared both
matrices. On these fixtures the first matrix optimization to evaluate
is avoiding list scans and structural equality in the selector by
assigning stable control indices during shared graph setup. Squaring
also accounts for roughly half of the retained stacks, so reducing the
cost of composing rows remains relevant after selector work.

## Upstream equivalences

| Case | Region-control stacks | Snapshot partition | Silent frontier | Outer novelty | Final comparison | Partition combines |
|---|---:|---:|---:|---:|---:|---:|
| `fuzz100k-214` | 316 | 161 | 67 | 25 | 8 | 142 |
| `fuzz100k-144` | 315 | 276 | 20 | 0 | 1 | 126 |
| `fuzz100k-209` | 317 | 230 | 24 | 10 | 11 | 64 |

Partition samples overwhelmingly included `SPP.regionCombine`.
The breakpoint runs saw five partitions on 214, four on 144, and
five on 209. On 214, silent successors made 171 memo lookups and
83 actual image calls. Grouping and novelty accounted for 53 of the
67 silent-frontier samples. The profile points first to the cost
of intersecting and subtracting diagrams as the snapshot partition
splits regions.

The 199 and 144 history-erasure cases rejected before any partition.
Silent frontier closure accounted for 185 of 302 and 182 of 301
retained stacks, respectively. Grouping was the largest frontier
component at 106 and 101 samples. These cases have small absolute
gaps despite their large ratios.

## Evidence and reproduction

Perf counters were unavailable on this host. GDB sampled each
workload 320 times at pseudorandom intervals. The inferior ran on CPU
4, while GDB ran on CPUs 0–3 and 5. The tables exclude stacks without
a region-control frame. Each retained stack goes into one phase.
The separate breakpoint pass counts entries in the compiled symbols.
The debugger perturbs execution, so its counts serve as attribution
evidence. The timing table uses the earlier warmed-KATch run.
Executable and input hashes matched the extended baseline. All 22,650
sampled-check verdicts and seven breakpoint-check verdicts matched.

From the repository root, use the baseline binary recorded in the
manifest. Set `scratch` and `profile` to fresh directories.

```sh
bin="$PWD/lean/.lake/build/bin/netkat-full-bench"
base="$PWD/benchmarks/full/extended/results/cpu4"
tools="$PWD/benchmarks/full/extended/results/cpu4-loss-profile"
sampler="$PWD/benchmarks/full/results/frontier-shared-profile/sample.gdb.py"
scratch=$(mktemp -d)
profile=$(mktemp -d)
for entry in matrix-16-reorder:1100 matrix-16-missing:1200 \
  fuzz100k-214:600 fuzz100k-144:650 fuzz100k-209:1100 \
  fuzz100k-199-erase-dup:9000 fuzz100k-144-erase-dup:9000; do
  name=${entry%:*}
  export DYNETKAT_PROFILE_INPUT="$base/inputs/$name.postfix"
  export DYNETKAT_PROFILE_COUNT="${entry#*:}"
  export DYNETKAT_PROFILE_TRIALS="$scratch/$name.trials.csv"
  export DYNETKAT_PROFILE_STACKS="$scratch/$name.stacks.jsonl"
  taskset -c 0-3,5 gdb -q -nx -batch -x "$sampler" "$bin"
  export DYNETKAT_PROFILE_TRIALS="$scratch/$name.count-trial.csv"
  export DYNETKAT_PROFILE_CALLS="$scratch/$name.calls.jsonl"
  taskset -c 0-3,5 gdb -q -nx -batch -x "$tools/count.gdb.py" "$bin"
done
python3 "$tools/summarize.py" "$base" "$scratch" "$bin" "$profile"
```

[Profile manifest](results/cpu4-loss-profile/manifest.json) ·
[Stack counts](results/cpu4-loss-profile/stack-counts.csv) ·
[Call counts](results/cpu4-loss-profile/call-counts.csv) ·
[Raw compressed stacks and probes](results/cpu4-loss-profile/)
