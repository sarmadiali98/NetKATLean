# Flip and Increment loss profile

The CPU 4 profile used the pinned frozen KATch source to regenerate
inputs. All six input hashes match the frozen lock. All 14,700 checks
matched the expected verdict. GDB sampled 160 stacks per case.

| Case | Binary product | Composition | Union | Compilation memo |
|---|---:|---:|---:|---:|
| inc-32 | 126 | 129 | 72 | 54 |
| inc-37 | 129 | 127 | 76 | 43 |
| inc-55 | 130 | 131 | 91 | 37 |
| flip-36 | 0 | 52 | 36 | 99 |
| flip-38 | 0 | 34 | 27 | 100 |
| flip-43 | 0 | 39 | 42 | 108 |

Counts overlap and include ancestor frames. Inlining and tail calls can
hide frames. The debugger perturbs timing, so these counts describe
where sampled execution occurred.

Increment spends most sampled stacks in binary composition. Inspect
`binaryProduct` for repeated row products and redundant construction.
Flip has more compilation, interning and union work. Inspect repeated
compiled subterms and arena lookups before introducing another cache.

The [manifest](manifest.json), [counts](counts.csv), compressed stacks
and [sampler](sample.gdb.py) are included. Run the sampler with `INPUT`,
`COUNT`, `TRIAL` and `STACKS` set to the input path, repetition count
and output paths. Pin GDB off CPU 4. The sampler pins its inferior to CPU 4.

No checker changes were made. The frozen artifact remains intact.
