"""Build and run the standalone Route project in a fresh directory."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

PACKAGE = Path(__file__).resolve().parent
PROJECT = PACKAGE / "examples/route"


def main() -> None:
    lock = json.loads((PROJECT / "lake-manifest.json").read_text())
    cache = (PACKAGE / ".lake/packages").resolve()
    if not cache.is_dir():
        raise SystemExit("Build NetKATLean dependencies before testing the consumer")
    env = dict(os.environ)
    for key in ("LEAN_PATH", "LEAN_SRC_PATH"):
        env.pop(key, None)
    with tempfile.TemporaryDirectory(prefix="route-tutorial-") as tmp:
        root = Path(tmp)
        for name in ("Route.lean", "Main.lean", "lakefile.toml", "lean-toolchain"):
            shutil.copy2(PROJECT / name, root / name)
        for entry in lock["packages"]:
            if entry["type"] == "path":
                entry["dir"] = str((PROJECT / entry["dir"]).resolve())
        (root / "lake-manifest.json").write_text(json.dumps(lock))
        (root / ".lake").mkdir()
        (root / ".lake/packages").symlink_to(cache, target_is_directory=True)
        subprocess.run(["lake", "build"], cwd=root, env=env, check=True)
        subprocess.run(["lake", "exe", "route-demo"], cwd=root, env=env, check=True)


if __name__ == "__main__":
    main()
