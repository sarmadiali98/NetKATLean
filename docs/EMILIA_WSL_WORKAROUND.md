# NetKATLean benchmark on WSL 2

WSL 2 and virtual machines may not expose the Linux CPU frequency interface.
The standard runner records `"governor": "unavailable"` when the selected
CPU's scaling governor cannot be read. No local patch or runner copy is needed.

From the activated environment for step 6A, run

```bash
cd "$DNK_REPO"
export BENCH_CPU="$(python3 -c 'import os; print(min(os.sched_getaffinity(0)))')"
export BENCH_OUT="$HOME/netkat-comparison/results-reproduction-wsl-1"
python3 benchmarks/dup-free/run.py "$BENCH_OUT" \
  --katch-source "$KATCH_REPO" \
  --jar "$KATCH_JAR" \
  --cpu "$BENCH_CPU"
```

Choose a new output directory. Both engines remain pinned to the selected
logical CPU through `taskset`. Report the virtualization environment when
sharing results. Guest CPU affinity does not guarantee a dedicated host core,
and missing governor metadata limits hardware comparisons.
