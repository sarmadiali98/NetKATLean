"""Inventory the local source candidate and verify its SHA-256 hashes."""
import argparse
import hashlib
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
INVENTORY = Path("artifact/inventory.sha256")
ROOT_FILES = {".dockerignore", ".gitignore", "README.md", "ARCHITECTURE.md",
              "PLAN.md", "PROGRESS.md"}
DIRECTORIES = {"artifact", "benchmarks", "docs", "lean", "packages", "python",
               "scripts", "docker"}


def selected(path: Path) -> bool:
    parts = path.parts
    if not parts or path == INVENTORY:
        return False
    if any(p in {".git", ".lake", ".venv", "__pycache__", ".pytest_cache",
                 ".agents", ".codex", "tmp", "output"} for p in parts):
        return False
    if path.name in {"AGENTS.md", "CLAUDE.md", ".env"}:
        return False
    return (str(path) in ROOT_FILES or parts[0] in DIRECTORIES or
            (len(parts) > 2 and parts[:2] == (".github", "workflows")))


def candidates() -> list[Path]:
    raw = subprocess.check_output(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=ROOT)
    paths = {Path(s.decode()) for s in raw.split(b"\0") if s}
    return sorted((p for p in paths if selected(p)), key=lambda p: p.as_posix())


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def render(paths: list[Path]) -> str:
    lines = []
    for path in paths:
        if path.is_absolute() or ".." in path.parts or "\n" in str(path):
            raise ValueError(f"Unsafe path: {path}")
        full = ROOT / path
        if full.is_symlink() or not full.is_file():
            raise ValueError(f"Missing, nonregular or symbolic link: {path}")
        lines.append(f"{digest(full)}  {path.as_posix()}\n")
    return "".join(lines)


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    mode = p.add_mutually_exclusive_group(required=True)
    mode.add_argument("--write", action="store_true", help="refresh from the Git working tree")
    mode.add_argument("--check", action="store_true", help="verify the saved inventory")
    args = p.parse_args()
    inventory = ROOT / INVENTORY
    if args.write:
        paths = candidates()
        inventory.write_text(render(paths))
    else:
        lines = inventory.read_text().splitlines(keepends=True)
        paths = []
        for line in lines:
            checksum, name = line.rstrip("\n").split("  ", 1)
            if len(checksum) != 64 or not selected(Path(name)):
                raise ValueError(f"Invalid inventory entry: {name}")
            paths.append(Path(name))
        if len(paths) != len(set(paths)) or paths != sorted(paths, key=lambda p: p.as_posix()):
            raise ValueError("Inventory order or uniqueness differs")
        if (ROOT / ".git").exists() and paths != candidates():
            raise ValueError("Working tree file list differs, refresh the inventory")
        if inventory.read_text() != render(paths):
            raise ValueError("File content differs from inventory")
    print(f"{len(paths)} candidate files verified")


if __name__ == "__main__":
    main()
