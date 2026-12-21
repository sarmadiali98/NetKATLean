"""Regression tests for the restricted native temporal adapter."""
import unittest

from cases import accepts, atom, both, choice, ever, guard, neg, previous, seq, star, write
from rules import accepts as rules_accepts, parse_rules
from run import policy


class SourceTests(unittest.TestCase):
    def test_initial_and_previous(self):
        self.assertFalse(accepts(guard(previous(atom(0))), 0))
        self.assertTrue(accepts(seq(write(1), guard(previous(atom(0)))), 0))
        self.assertFalse(accepts(seq(write(1), guard(previous(atom(1)))), 0))
        self.assertTrue(accepts(seq(write(0), guard(previous(atom(0)))), 0))

    def test_nested_and_iteration(self):
        self.assertTrue(accepts(seq(write(1), write(2), guard(previous(previous(atom(0))))), 0))
        self.assertTrue(accepts(seq(star(write(1)), guard(ever(atom(1)))), 0))
        self.assertFalse(accepts(seq(star(write(1)), guard(ever(atom(2)))), 0))
        self.assertTrue(accepts(seq(choice(write(1), write(2)), guard(both(atom(2), neg(atom(1))))), 0))

    def test_write_translation_samples_new_head(self):
        self.assertEqual(policy(write(2)), "(pt<-2;dup)")


class RuleTests(unittest.TestCase):
    def test_priority_and_cycles(self):
        rules = parse_rules("===\n[pt=0,state=1] ==> {{pt<-accept}}\n"
                            "[state=1] ==> {{state<-1}}\n[] ==> drop\n===\n")
        self.assertTrue(rules_accepts(rules, 0))
        self.assertFalse(rules_accepts(rules, 1))
        reverse = list(reversed(rules))
        self.assertFalse(rules_accepts(reverse, 0))

    def test_unknown_fields_and_actions_rejected(self):
        for rule in ("[sw=A] ==> id", "[] ==> flood", "[state=x] ==> drop"):
            with self.subTest(rule=rule), self.assertRaises(ValueError):
                parse_rules(f"===\n{rule}\n===\n")


if __name__ == "__main__":
    unittest.main()
