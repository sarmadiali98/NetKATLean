"""Regression tests for optional dup-free benchmark host metadata."""
import importlib.util
from pathlib import Path
from unittest.mock import patch

import pytest

SCRIPT = Path(__file__).resolve().parents[2] / "benchmarks/dup-free/run.py"
SPEC = importlib.util.spec_from_file_location("dup_free_runner", SCRIPT)
runner = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(runner)


def test_governor_available():
    with patch.object(Path, "read_text", return_value="performance\n") as read:
        assert runner.read_cpu_governor(4) == "performance"
    read.assert_called_once_with(encoding="ascii")
    with patch.object(Path, "read_text", autospec=True, return_value="powersave") as read:
        runner.read_cpu_governor(7)
    assert read.call_args.args[0] == Path(
        "/sys/devices/system/cpu/cpu7/cpufreq/scaling_governor"
    )


@pytest.mark.parametrize("error", [FileNotFoundError(), PermissionError(), OSError("I/O error"),
                                  UnicodeDecodeError("ascii", b"\\xff", 0, 1, "invalid")])
def test_governor_unavailable(error):
    with patch.object(Path, "read_text", side_effect=error):
        assert runner.read_cpu_governor(4) == "unavailable"


def test_empty_governor_unavailable():
    with patch.object(Path, "read_text", return_value=" \n"):
        assert runner.read_cpu_governor(4) == "unavailable"


@pytest.mark.parametrize("error", [FileNotFoundError(), PermissionError()])
def test_manifest_and_commands_without_governor(tmp_path, monkeypatch, error):
    import json
    import sys

    original_read = Path.read_text

    def read_text(path, *args, **kwargs):
        if path.name == "scaling_governor":
            raise error
        return original_read(path, *args, **kwargs)

    def make_corpus(directory, _katch):
        directory.mkdir()
        return [{"case": "example", "expected": True}]

    commands = []

    def collect(command, _seconds, _path):
        commands.append(command)
        return "true,1,2\n" * int(command[-1]), 0, False, 3

    monkeypatch.setattr(Path, "read_text", read_text)
    monkeypatch.setattr(runner, "make_corpus", make_corpus)
    monkeypatch.setattr(runner, "collect", collect)
    monkeypatch.setattr(runner, "digest", lambda _path: "test-hash")
    monkeypatch.setattr(runner, "capture", lambda command: (
        runner.KATCH_REV if "rev-parse" in command else "" if "status" in command else "test"
    ))
    monkeypatch.setattr(runner.subprocess, "check_output", lambda *a, **kw: "lake test")
    output = tmp_path / "results"
    monkeypatch.setattr(sys, "argv", [
        str(SCRIPT), str(output), "--katch-source", str(tmp_path),
        "--jar", str(tmp_path / "test.jar"), "--cpu", "4",
        "--blocks", "1", "--warmup", "1", "--samples", "1", "--no-deadline",
    ])
    assert runner.main() == 0
    manifest = json.loads((output / "manifest.json").read_text())
    assert manifest["governor"] == "unavailable"
    assert all(command[:3] == ["taskset", "-c", "4"] for command in commands)
    assert manifest["commands"]["lean"][:3] == ["taskset", "-c", "4"]
    assert manifest["commands"]["katch"][:3] == ["taskset", "-c", "4"]
    assert (output / "raw.csv").exists()
    assert (output / "summary.csv").exists()
