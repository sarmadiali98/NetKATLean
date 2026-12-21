"""Negative validation tests for Temporal review evidence."""
import unittest

from audit import validate_pair, verify_hash
from pathlib import Path
import tempfile


class AuditTests(unittest.TestCase):
    def test_changed_expected_rejected(self) -> None:
        expected = {"case": 0, "expected": False, "observed": False}
        with self.assertRaises(ValueError):
            validate_pair(dict(expected, expected=True), expected)

    def test_missing_case_rejected(self) -> None:
        with self.assertRaises(ValueError):
            validate_pair({}, {"case": 0})

    def test_corrupted_hash_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "evidence"
            path.write_text("original")
            with self.assertRaises(ValueError):
                verify_hash(path, "0" * 64)


if __name__ == "__main__":
    unittest.main()
