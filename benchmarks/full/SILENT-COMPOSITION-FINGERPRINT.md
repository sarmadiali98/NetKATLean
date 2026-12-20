# Fingerprint lookup for silent composition

With shared setup restored, the 16-slot memo was 3.5% faster at the
median across all 20 case ratios versus keyed-visited. It improved
15 of the 20 case medians. The geometric mean ratio was 0.970×.
It beat warmed KATch on 11 of 20 cases in this replay. The cycle
without `dup` was effectively flat against keyed-visited and still
took about 3.7× warmed KATch time.

| Case | Keyed-visited (ms) | Fingerprint memo (ms) | Warmed KATch (ms) | Change vs baseline |
|---|---:|---:|---:|---:|
| Cycle without `dup` | 0.490 | 0.491 | 0.132 | +0.2% |
| `e4` vs `e5` | 0.683 | 0.658 | 0.405 | −3.7% |
| `e4` vs `e6` | 0.883 | 0.817 | 0.566 | −7.5% |
| Test commutation after star | 1.146 | 1.095 | 2.091 | −4.4% |
| `dup*` vs 12-step approximation | 0.865 | 0.879 | 1.288 | +1.6% |
| Snapshot before vs after | 0.224 | 0.237 | 0.284 | +5.8% |

These are single-replay estimates. The 5.8% loss on snapshot before
versus after was the largest observed regression. The suite also
includes cases that bypass silent frontier memoization, where timing
differences can reflect run variation.

The per-check memo retains 16 entries across silent frontier closures.
It replaces the [list-based LRU](SILENT-COMPOSITION-LRU.md) with a
direct-mapped array indexed by the mixed fingerprints of the ordered
SPP operands. A lookup checks the full fingerprint in that slot and
uses exact diagram equality before returning a hit. Misses replace
the selected slot. This trades the LRU's replacement policy for one
slot lookup per call.

The first replay used the function-returning setup interface inherited
from the LRU experiment. Inspection of the generated C showed that
Lean turned the control-state and memo parameters into parameters of
the setup function itself. Each residual plan miss therefore rebuilt
silent setup. The first run was 4.2% slower at the median and its
`dup-star-vs-12` time was 3.11× keyed-visited. The final replay uses
explicit prepared-closure structures and a separate setup call per
operand. Generated C confirms that residual plan construction invokes
the prepared closures rather than recompiling their rows.
[First replay medians](results/silent-composition-fingerprint/pre-sharing/summary.csv) ·
[Observations](results/silent-composition-fingerprint/pre-sharing/observations.csv) ·
[Manifest](results/silent-composition-fingerprint/pre-sharing/manifest.json)

Each entry proves that its result equals `RegionSearch.image` on its
stored operands. A hit transports that equation using the exact
operand equality. A miss computes `image` directly. Collisions can
change which compositions are reused. `RegionSearch.exploreMemo_eq`
still proves that the frontier result is independent of memo state,
and `Full.regionCheck_eq_check` retains its existing statement.

The paired replay ran on CPU 4 with the pinned KATch revision and JAR,
one persistent JVM warmed with 150 calls per case, seven samples per
case and engine, and no timeout. The baseline executable and all 20
input hashes match the keyed-visited archive. All 700 timed verdicts
matched expectations and all 100 summary medians were verified
against the raw observations. Parse time is recorded separately.

To reproduce, build `netkat-full-bench` in `lean/` and provide a separate
keyed-visited executable. Run from the repository root with the pinned
KATch checkout.

```sh
python3 benchmarks/full/run.py /path/to/KATch-pinned /path/to/new-results \
  --cpu 4 --regions --baseline-regions /path/to/keyed-visited
```

[Summary](results/silent-composition-fingerprint/summary.csv) ·
[Raw observations](results/silent-composition-fingerprint/observations.csv) ·
[Run manifest](results/silent-composition-fingerprint/manifest.json)

## Confirmation replay

A second paired run used identical executable hashes, input hashes,
and KATch revision and JAR. The CPU 4 protocol used the same persistent
JVM, 150 warmup calls per case, seven samples per case and engine, and
no timeout. All 700 verdicts matched and all 100 medians were verified
against the raw observations.

| Case | First change vs keyed-visited | Repeat keyed-visited (ms) | Repeat memo (ms) | Repeat change |
|---|---:|---:|---:|---:|
| `e4` vs `e5` | −3.7% | 0.644 | 0.641 | −0.5% |
| `e4` vs `e6` | −7.5% | 0.851 | 0.838 | −1.5% |
| Test commutation after star | −4.4% | 1.139 | 1.103 | −3.1% |
| Cycle without `dup` | +0.2% | 0.512 | 0.505 | −1.4% |

The median case improved by 1.5%, down from 3.5% in the first
run. The geometric mean ratio was 0.989×, and 13 of 20 case medians
improved. Eleven cases were faster in both runs. Star commutation
retained a 3–4% gain across both runs. The equivalent cycles stayed
ahead by smaller margins, so their original speedups did not reproduce
at the same magnitude. The cycle without `dup` remained roughly flat.
The memo beat warmed KATch on 8 of 20 cases in the repeat, compared
with 11 of 20 in the first run.

[Repeat summary](results/silent-composition-fingerprint/confirmation/summary.csv) ·
[Repeat raw observations](results/silent-composition-fingerprint/confirmation/observations.csv) ·
[Repeat manifest](results/silent-composition-fingerprint/confirmation/manifest.json)

## Promotion review

Keep the bounded memo in the full-history checker. The two paired runs
show a modest benefit across the suite and a repeatable gain on star
commutation. Exact operand equality and the bounded per-check lifetime
keep the correctness and memory costs local to silent frontier search.
The largest repeated slowdown was snapshot before versus after at
5.8% and 3.3%. The 16-step silent chain and `dup-star-vs-12` were also
slower in both runs. Retain keyed-visited as the comparison build.
