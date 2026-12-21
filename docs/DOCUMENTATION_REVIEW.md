# Documentation review and handoff

## Review procedure

Use [the README](../README.md) for entry points and
[architecture](../ARCHITECTURE.md) for proof boundaries. The
[active roadmap](EXTENSION_ROADMAP.md) supersedes chronological plans.

- [x] Check local inline Markdown links with `python3 -B scripts/audit-doc-links.py`.
- [x] Correct the three missing regression-file links found by that check.
- [x] Update the repository name and clone instructions while retaining the
  DyNetKATLean package and historical evidence identifiers.
- [ ] Review external URLs, anchors, command examples and stale claims manually.
  The link audit checks local paths only and does not validate anchors or URLs.
  It permits two explicitly listed links to historical generated outputs
  in `benchmarks/dup-free/WARMED.md`, which are absent from source archives.
- [ ] Review the exact public distribution for rights and notices using the
  [release plan](ARTIFACT_RELEASE_PLAN.md). The Temporal patch context and
  project license remain unresolved.
- [ ] Independently review the documents below. Record specific findings,
  proposed corrections and evidence before marking a section complete.
- [x] Record [hosted CI](https://github.com/sarmadiali98/NetKATLean/actions/runs/50837762766): all four jobs passed.

## Independent review scope

| Documents | Questions to check | Review |
| --- | --- | --- |
| [README](../README.md), [architecture](../ARCHITECTURE.md), [interfaces](EXTENSION_INTERFACES.md) | Can a new user identify the supported imports, finite schemas and theorem boundaries? | Pending |
| [Roadmap](EXTENSION_ROADMAP.md), [progress](../PROGRESS.md), [release plan](ARTIFACT_RELEASE_PLAN.md), [A2](A2_CLEAN_BUILD.md) | Are completion claims backed by current evidence, with remaining blockers explicit? | Pending |
| [Temporal conformance](TEMPORAL_CONFORMANCE.md), [bug report](TEMPORAL_RULE_BUG.md), [native review](../benchmarks/temporal-review/README.md) | Are source proofs, upstream failures and experimental corrections clearly separated? | Pending |
| [Evaluation](../benchmarks/evaluation/README.md), [phase accounting](../benchmarks/phase-evaluation/README.md), [native DyNetiKAT](../benchmarks/dynet-evaluation/README.md) | Are workload, timing boundaries, losses and historical comparisons stated accurately? | Pending |
| [Route tutorial](../packages/NetKATLean/examples/route/README.md), [Temporal tutorial](../packages/NetKATLean/examples/temporal/README.md) | Can a standalone user follow the commands and understand the proof obligations? | Pending |

## Remaining document inventory

Review the other documents in `docs/` and the benchmark and package READMEs
for stale links, commands and claims. Historical audits and plans describe
the state at the time they were written. Preserve their evidence and label
superseded claims when they could mislead a current reader.

- [ ] Review historical architecture, extraction and design documents.
- [ ] Review paper conformance, proof inventories and residual assumptions.
- [ ] Review benchmark reproduction guides and frozen evidence instructions.
- [ ] Review all package consumer and tutorial instructions.
- [ ] Recheck CI and Docker instructions on a clean checkout.

## Findings

Record each finding with a file and section, the claim or command at issue,
its supporting evidence, and a proposed correction. Keep unresolved findings
visible. Do not infer general native-tool correctness from finite agreement.
