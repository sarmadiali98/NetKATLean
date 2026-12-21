# DyNetiKAT Campaign D evidence

The [ledger](campaign-d/attempts.jsonl) and [manifest](campaign-d/manifest.json)
are byte-for-byte copies of the historical Campaign D records. Their
SHA-256 hashes are pinned in [audit.py](audit.py). They retain original
absolute paths as provenance. Those paths are identifiers and are never
opened by the default audit.

The campaign contains 300 paired execution blocks, 960 tool observations,
24 configurations and ten repetitions. Each block records verdicts,
timing phases, exit codes and hashes of the original stdout and stderr.
The audit checks the schedule, verdicts and timing boundaries and
recomputes the geometric means of median matched ratios.

| Measurement | DyNetiKAT / Lean |
|---|---:|
| End to end | 215.67× |
| Checking | 1,635.54× |

These are historical six-CPU measurements of the specific instrumented
implementations and workloads. Shared preparation is separate from the
checking intervals. They do not measure the current checkout's execution
time. See [Campaign D](../../docs/DYNETIKAT_V11_CAMPAIGN_D.md) for the
measurement boundaries and per-configuration results.

## Verify

```sh
python3 benchmarks/dynetkat-native/audit.py
```

The full original raw logs occupy about 1.1 GB and are not included here.
When the original archive is available, verify its stdout and stderr and
the generated input hashes as well. Paths may point to a relocated copy.

```sh
python3 benchmarks/dynetkat-native/audit.py \
  --archive /path/to/main-modern --inputs-root /path/to/generated
```

The default audit validates the copied ledger against its pinned hashes.
It cannot independently reconstruct or authenticate omitted raw logs.
The original campaign used the pinned revisions, binaries and six-CPU
environment recorded in the manifest.
