# Selective compilation cache

The experiment bypassed compilation-cache entries for identity and drop.
Lean built the checker. All 4,608 paired full-corpus verdicts matched
the frozen lock on CPU 4, using two rounds of three checks per engine.

| Median change | Full corpus |
|---|---:|
| All 384 cases | −0.69% |
| Flip | −2.44% |
| Increment | +0.38% |

A targeted repeat on 19 cases found slowdowns of 0.4–3.7% on eight
Increment cases. The experiment was rejected and the original checker
restored.

The patch, drivers and raw observations are archived here. The frozen
artifact remains intact.
