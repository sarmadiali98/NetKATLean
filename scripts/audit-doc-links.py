"""Check local inline Markdown links in the source candidate.

External URLs, anchors and reference-style links need separate review.
"""
from pathlib import Path
import re
import subprocess
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parents[1]
LINK = re.compile(r"(?<!!)\[[^\]\n]*\]\(([^\s)]+)(?:\s+[^)]*)?\)")
# Historical generated outputs are intentionally absent from source archives.
HISTORICAL_OUTPUTS = {
    ("benchmarks/dup-free/WARMED.md", "../../output/pdf/NetKATLean-KATch-warmed.pdf"),
    ("benchmarks/dup-free/WARMED.md", "../../output/unlimited/STATUS.md"),
}
SCHEME = re.compile(r"^(?:[a-zA-Z][a-zA-Z0-9+.-]*:|#|//)")


def main() -> None:
    raw = subprocess.check_output(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=ROOT
    )
    paths = [Path(s.decode()) for s in raw.split(b"\0") if s]
    errors = []
    checked = 0
    for path in sorted(set(paths)):
        if path.suffix.lower() != ".md" or path.name == "AGENTS.md":
            continue
        if any(part in {"tmp", "output", ".lake", ".venv"} for part in path.parts):
            continue
        for number, line in enumerate((ROOT / path).read_text().splitlines(), 1):
            for match in LINK.finditer(line):
                target = match.group(1).strip("<>")
                if SCHEME.match(target):
                    continue
                local = unquote(target.split("#")[0].split("?")[0])
                if not local:
                    continue
                checked += 1
                if (path.as_posix(), local) in HISTORICAL_OUTPUTS:
                    continue
                if not (ROOT / path.parent / local).exists():
                    errors.append(f"{path}:{number}: {target}")
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"Checked {checked} local inline Markdown links with {len(HISTORICAL_OUTPUTS)} historical output exceptions")


if __name__ == "__main__":
    main()
