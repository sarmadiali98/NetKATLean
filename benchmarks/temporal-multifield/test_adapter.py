"""Tests for exact-address rules and cross-field history."""
import unittest

from cases import accepts, atom, both, ever, previous, seq, test, write
from run import native_accepts, parse_rules


class AdapterTests(unittest.TestCase):
    def test_cross_field_history(self):
        policy = seq(write(0, 1), write(1, 1), test(ever(both(atom(0, 1), atom(1, 0)))))
        self.assertTrue(accepts(policy, (0, 0)))
        self.assertFalse(accepts(seq(write(0, 1), test(previous(atom(1, 1)))), (0, 0)))

    def test_exact_address_rules(self):
        rules = parse_rules("===\n[src=167772161/32,state=1] ==> {{pt<-accept}}\n[] ==> drop\n===\n")
        self.assertTrue(native_accepts(rules, (0, 0)))
        self.assertFalse(native_accepts(rules, (1, 0)))
        with self.assertRaises(ValueError):
            parse_rules("===\n[src=167772160/24] ==> id\n===\n")


if __name__ == "__main__":
    unittest.main()
