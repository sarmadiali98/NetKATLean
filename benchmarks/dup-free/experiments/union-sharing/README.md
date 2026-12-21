# Identical union branches

The compiler skipped compiling a duplicate union branch when both
operands were syntactically equal. Lean verified the result.
All 1,008 paired verdicts matched on CPU 4. Median time decreased 0.23%,
while the Flip median increased 1.33%. The experiment was rejected.
