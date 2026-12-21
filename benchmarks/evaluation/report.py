"""Summarize case medians from the E1 full-history runs."""
import csv
import math
from pathlib import Path
import statistics

HERE = Path(__file__).resolve().parent


def main() -> None:
    for suite in ("full", "extended", "network"):
        rows = list(csv.DictReader((HERE / "e1" / suite / "summary.csv").open()))
        ratios = [float(r["regions_median_ns"]) / float(r["katch_median_ns"]) for r in rows]
        geo = math.exp(statistics.mean(map(math.log, ratios)))
        print(f"{suite}: {len(rows)} cases, regions/KATch geometric mean {geo:.2f}x, "
              f"range {min(ratios):.2f}–{max(ratios):.2f}x, "
              f"regions faster on {sum(r < 1 for r in ratios)} cases")
        for r, ratio in zip(rows, ratios):
            print(f"  {r['case']}: {int(float(r['regions_median_ns'])) / 1e6:.3f} ms "
                  f"vs {int(float(r['katch_median_ns'])) / 1e6:.3f} ms ({ratio:.2f}x)")


if __name__ == "__main__":
    main()
