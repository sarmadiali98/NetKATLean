# Combined optimization experiment

A is the fingerprint equality prefilter, B is uniform-row normalization,
and C is packet-set key filtering. The paired CPU 4 test compared the
baseline, each individual change, and combinations AB and AC on 56
frozen-hash inputs. Each engine ran three checks per process in three
randomized rounds. All 3,024 verdicts matched.

| Variant | Faster cases | Median time change | Geometric mean change |
|---|---:|---:|---:|
| A | 33/56 | −0.99% | −1.02% |
| B | 33/56 | −0.76% | −0.55% |
| C | 28/56 | −0.02% | −0.18% |
| AB | 29/56 | −0.26% | +0.43% |
| AC | 31/56 | −0.20% | −0.43% |

Changes use per-case medians relative to the baseline. Both combined
builds passed Lean compilation and preserved the correctness proofs.
Neither combination showed a useful advantage over A alone. AB slowed
flip-1 by 75.3% in this run. Short timings can be noisy.

Both combinations were rejected. The original source and executable
hash were restored. The frozen artifact remains intact.

The individual patches are in the sibling experiment directories. Apply
A followed by B or C to reproduce each combination. The driver accepts
a directory containing the six named binaries and a directory of
regenerated frozen-hash inputs as its two arguments. Build inputs with
the frozen KATch revision.
