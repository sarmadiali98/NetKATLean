"""Generate phase medians and qualified historical comparison tables."""
import argparse
import csv
import json
from pathlib import Path
import statistics

from audit import HERE, ROOT, audit, csv_rows


def median(rows, field):
    return statistics.median(int(r[field]) for r in rows)


def comparisons(path, engines):
    rows = csv_rows(path)
    ratios = []
    for engine in engines:
        ratios.append(statistics.geometric_mean(
            int(r[engine + "_median_ns"]) / int(r["lean_median_ns"]) for r in rows))
    return len(rows), ratios


def generate(folder):
    audit(folder)
    lean = csv_rows(folder / "lean.csv")
    native = json.loads((folder / "native.json").read_text())
    katch = csv_rows(folder / "katch.csv")
    summaries = []
    for suite in ("scoped", "temporal"):
        rows = [r for r in lean if r["suite"] == suite]
        for case in dict.fromkeys(r["case"] for r in rows):
            group = [r for r in rows if r["case"] == case]
            summaries.append(dict(engine="Lean " + suite, case=case, samples=len(group),
                **{k: median(group, k) for k in ("guard_ns", "compile_ns", "direction_ns", "check_ns")}))
    for engine, rows, fields in (
        ("Native scoped", native, ("parse_ns", "automata_ns", "witness_ns", "other_ns", "check_ns")),
        ("KATch stack-free", katch, ("cache_ns", "parse_ns", "check_ns"))):
        for case in dict.fromkeys(r["case"] for r in rows):
            group = [r for r in rows if r["case"] == case]
            summaries.append(dict(engine=engine, case=case, samples=len(group),
                                  **{k: median(group, k) for k in fields}))
    fields = ["engine", "case", "samples", "guard_ns", "compile_ns", "direction_ns",
              "cache_ns", "parse_ns", "automata_ns", "witness_ns", "other_ns", "check_ns"]
    import io
    buf = io.StringIO()
    writer = csv.DictWriter(buf, fieldnames=fields, lineterminator="\n")
    writer.writeheader()
    writer.writerows(summaries)
    phase_csv = buf.getvalue()
    lines = ["# Evaluation comparisons", "",
             "## Historical checker-only ratios", "",
             "Each ratio is the geometric mean of per-case native or KATch median divided by the Lean median.",
             "Ratios above one favor Lean for the measured interval. These are descriptive, unequal-work comparisons.",
             "", "| Suite | Cases | Native / Lean | KATch / Lean |", "|---|---:|---:|---:|"]
    for title, path, engines in (
        ("Stack-free initial", "stackat/results-three-way", ("native", "katch")),
        ("Stack-free held out", "stackat/results-heldout-three-way", ("native", "katch")),
        ("Scoped, Lean first", "stackat-scoped/results-lean-first", ("native",)),
        ("Scoped, native first", "stackat-scoped/results-native-first", ("native",))):
        count, ratios = comparisons(ROOT / "benchmarks" / path / "summary.csv", engines)
        lines.append(f"| {title} | {count} | {ratios[0]:.2f}x | " +
                     (f"{ratios[1]:.2f}x" if len(ratios) > 1 else "N/A") + " |")
    lines += ["", "Stack-free runs use 15 samples and 64 warmups. Scoped runs use 7 samples and 8 warmups.",
              "Native StacKAT constructs ordering witnesses. Lean and KATch return Boolean results.",
              "Native AST interning persists. KATch clears caches before parsing.",
              "Scoped saves have no KATch encoding in this comparison. No general stack result follows.",
              "", "## Fresh phase probe", "",
              "CPU 4, one warmup and three samples. Per-case phase medians are in [phases.csv](phases.csv).",
              "These instrumented runs diagnose cost placement and do not replace the historical timing runs.",
              "The native scoped probe and Lean scoped probe measure different work. Temporal cases are Lean-only.",
              "KATch uses the stack-free corpus, which differs from the scoped corpus.",
              "", "## Temporal native comparisons", "",
              "The [single-field](../../temporal-native/README.md) and [two-field](../../temporal-multifield/README.md)",
              "ledgers compare Lean checking with native compilation including process startup.",
              "They do not establish speedups. Native rule interpretation and Lean checking answer a restricted",
              "singleton-ingress success question. Native compilation and Lean checking are separate tasks.",
              "Use the [Temporal scaling](../../temporal-scaling/README.md) ledger for syntax traversal and checking,",
              "with the caveat that the public check compiles again. The new probe stages the actual Lean pipeline.",
              ""]
    return phase_csv, "\n".join(lines)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("folder", type=Path, nargs="?", default=HERE / "cpu4")
    p.add_argument("--check", action="store_true")
    args = p.parse_args()
    csv_text, report = generate(args.folder)
    for name, contents in (("phases.csv", csv_text), ("report.md", report)):
        path = args.folder / name
        if args.check:
            if path.read_text() != contents:
                raise SystemExit(f"Stale {path}")
        else:
            path.write_text(contents)
