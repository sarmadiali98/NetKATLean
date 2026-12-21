"""Regression checks for the offline StacKAT evidence audit."""
import importlib.util
from pathlib import Path
import shutil

import pytest

ROOT = Path(__file__).resolve().parents[2]
HERE = ROOT / "benchmarks/stackat"


@pytest.fixture
def audit_module(monkeypatch):
    monkeypatch.syspath_prepend(str(HERE))
    spec = importlib.util.spec_from_file_location("stackat_evidence_audit", HERE / "audit.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def test_saved_stackat_evidence(audit_module):
    assert audit_module.audit(HERE / "results-three-way") == 210
    assert audit_module.audit(HERE / "results-heldout-three-way") == 450


@pytest.mark.parametrize("filename,old,new", [
    ("summary.csv", "identity-star,true,15", "identity-star,false,15"),
    ("observations.csv", "identity-star,0,true", "identity-star,0,false"),
    ("inputs.tsv", "identity-star", "changed-case"),
])
def test_reject_changed_evidence(audit_module, tmp_path, filename, old, new):
    directory = tmp_path / "evidence"
    shutil.copytree(HERE / "results-three-way", directory)
    path = directory / filename
    contents = path.read_text()
    assert old in contents
    path.write_text(contents.replace(old, new, 1))
    with pytest.raises(ValueError):
        audit_module.audit(directory)
