# Extend NetKAT with waypoint recording

`Waypoint.lean` defines a small extension operation, translates it to
assignment followed by `dup`, and proves what it emits. The two routes end
with the same packet but record different snapshots. The verified checker
distinguishes them.

From the repository root, run:

```sh
cd lean
lake env lean ../packages/NetKATLean/examples/waypoint/Waypoint.lean
```

The imports use the opt-in full-history interface. In the example, field 0
records the waypoint before delivery sets it to 1. The bypass records 1.
The `#guard` commands fail compilation if the checker disagrees with the
expected verdicts. `recordAt_emits` proves the operation's trace behavior.
For arbitrary programs, `Full.regionCheck_eq_check` connects the executable
checker to the reference checker, and `Full.check_correct` connects it to
the history semantics.

The package's standalone consumer test also compiles this file against the
package dependency. This example is a macro extension. A temporal predicate
requires additional monitor compilation and a preservation proof.
