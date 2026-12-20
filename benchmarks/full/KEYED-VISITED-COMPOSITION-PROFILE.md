# Successor composition and final-packet setup

On the keyed-visited checker, the cycle without `dup` still spends much
more sampled time in silent closure than in final-packet work. One
query made 32 silent-successor compositions. It built two accepting
relations, restricted them with two more compositions, and returned a
mismatch at its first final-packet comparison.

## CPU 4 diagnostics

The executable hash matched the keyed-visited manifest. GDB 17.1
collected 320 stacks per query on CPU 4 with pseudorandom requested
interrupts 6 to 22 ms apart and up to 64 frames per stack. The host's
`perf` settings denied event access. The table retains stacks with a
region-check or plan frame. Frame groups overlap and describe sample
counts, so they cannot assign elapsed time to individual operations.
The accepting-union group uses union frames within residual plan
construction. The final-comparison group includes region restriction
and comparison.

| Case | Checker stacks | Silent setup | Silent frontier | Successor image | Accepting union | Final comparison |
|---|---:|---:|---:|---:|---:|---:|
| Cycle without `dup` | 305 | 76 | 205 | 41 | 0 | 1 |
| `e4` vs `e5` | 305 | 52 | 118 | 18 | 0 | 4 |
| `e4` vs `e6` | 300 | 65 | 109 | 23 | 0 | 1 |
| Test commutation after star | 311 | 20 | 106 | 25 | 0 | 12 |

Within the cycle's 41 successor-image samples, 16 showed sparse row
construction and seven showed row joining. Cache or memo frames
appeared in 37. Their presence includes diagram work performed inside
the memoized operation. The star-commutation sample showed diagonal
construction on 10 of its 12 final-comparison stacks.
[Stack counts](results/keyed-visited-composition-profile/stack-counts.csv) ·
[Raw stacks](results/keyed-visited-composition-profile/stacks.jsonl.gz)

Separate breakpoint runs counted native entries for a single check per
case. The row joins below count entries inside silent closure. One
image can perform several row joins. The accepting unions are calls
from the plan builder. Comparison counts are entries to `agreesAt`,
with the restriction images counted separately.

| Case | Silent successor images | Silent row joins | Accepting unions | Restriction images | Final comparisons |
|---|---:|---:|---:|---:|---:|
| Cycle without `dup` | 32 | 78 | 2 | 2 | 1 |
| `e4` vs `e5` | 32 | 54 | 6 | 6 | 3 |
| `e4` vs `e6` | 44 | 81 | 6 | 6 | 3 |
| Test commutation after star | 42 | 90 | 8 | 10 | 5 |

The 32 images on the cycle without `dup` incurred more row joins than
the same number of images on `e4` versus `e5`. Image count alone
therefore misses differences in the shapes of the diagrams being
composed. Final restriction is a smaller candidate on this cycle, but
it may matter more for star commutation. The initial region admits all
input packets, so an identity case could avoid building a diagonal and
performing two compositions there. Any such case would need a Lean
certificate for the region and a new paired run.

For the larger composition cost, each `RegionSearch.image` call starts
with an empty SPP memo state. Testing whether the same composition
operands recur across frontier steps would establish whether sharing a
memo within a silent query is worth implementing. The current samples
do not measure cross-call reuse.
[Successor composition](../../packages/NetKATLean/NetKATLean/Full/RegionSearch.lean) ·
[Final-packet setup and comparison](../../packages/NetKATLean/NetKATLean/Full/Regions.lean) ·
[Breakpoint counts](results/keyed-visited-composition-profile/breakpoint-counts.csv) ·
[Raw breakpoint stacks](results/keyed-visited-composition-profile/breakpoints.jsonl.gz)

## Timing replay

The four-engine 20-case replay confirmed the same executable, workload
hashes, expected verdicts, and pinned KATch JAR as the keyed-visited
baseline. It used one warmed KATch JVM, 150 warmups per case, seven
samples per engine and case, and sequential execution on CPU 4 with
no deadline. All 560 timed verdicts matched. This was an unchanged
binary replay, separate from the debugger runs.

| Case | Keyed-visited saved Lean (ms) | Replay Lean (ms) | Replay KATch (ms) |
|---|---:|---:|---:|
| Cycle without `dup` | 0.491 | 0.492 | 0.123 |
| `e4` vs `e5` | 0.632 | 0.624 | 0.374 |
| `e4` vs `e6` | 0.847 | 0.836 | 1.423 |
| Test commutation after star | 1.154 | 1.145 | 0.847 |

[Replay medians](results/keyed-visited-composition-profile/summary.csv) ·
[Replay observations](results/keyed-visited-composition-profile/observations.csv) ·
[Replay manifest](results/keyed-visited-composition-profile/manifest.json)

## Reproduction

Run timing and debugger measurements sequentially. The cycle profile
used 30,000 checks, and the other three profiles used 22,000 each. All
96,000 debugger-run verdicts and all four breakpoint-run verdicts
matched expectations.

```bash
scratch=$(mktemp -d)
bin="$PWD/lean/.lake/build/bin/netkat-full-bench"
evidence=benchmarks/full/results/keyed-visited-composition-profile
python3 benchmarks/full/run.py /path/to/built/KATch "$scratch" --cpu 4 --regions
export DYNETKAT_PROFILE_INPUT="$scratch/inputs/upstream-cycle-delete-dup.postfix"
export DYNETKAT_PROFILE_COUNT=30000
export DYNETKAT_PROFILE_TRIALS="$scratch/cycle.trials.csv"
export DYNETKAT_PROFILE_STACKS="$scratch/cycle.stacks.jsonl"
export DYNETKAT_PROFILE_CALLS="$scratch/cycle.breakpoints.jsonl"
taskset -c 0-3,5 gdb -q -nx -batch \
  -x benchmarks/full/results/frontier-shared-profile/sample.gdb.py "$bin"
taskset -c 0-3,5 gdb -q -nx -batch -x "$evidence/count-composition.gdb.py" "$bin"
```
