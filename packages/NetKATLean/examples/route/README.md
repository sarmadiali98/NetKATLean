# Build a recording extension

[Route.lean](Route.lean) is a complete small extension. It defines a new
language and an independent trace semantics, then translates the recording
primitive to a NetKAT assignment followed by `dup`. Choice, sequencing and
unbounded finite repetition are included.

1. Define the packet schema with `FieldDD.schema d n`. Fields and values
   are finite, and all fields share the value domain.
2. Define source syntax in `Route` and its execution rules in `Runs`.
   A run returns snapshots in execution order and a final packet.
3. Translate each constructor in `compile`. A new primitive can expand
   to several existing NetKAT operations.
4. Prove both directions of the translation with `runs_sound` and
   `runs_complete`. The repetition proof handles every finite execution.
5. Transfer the result through `denote_eq_iff_emits` and
   `regionCheck_correct` to obtain `checker_correct`.
6. Test equivalent and inequivalent routes. `routes_differ` exhibits a
   snapshot distinction even though the two routes finish at value 1.

From the repository root:

```sh
(cd lean && lake env lean ../packages/NetKATLean/examples/route/Route.lean)
(cd packages/NetKATLean && ./verify.sh consumer-test)
```

The consumer test copies the example into a fresh Lake project that depends
on NetKATLean and builds it using the locked dependency revisions. To adapt
it, copy `Route.lean` into your own Lean library and add NetKATLean as a
Lake path dependency. Import `NetKATLean.Full` in the extension module.
Keep the source relation independent and prove a correspondence for each
new primitive. The same checker then applies to the compiled programs.

The theorem compares complete traces and final packets for all inputs.
It does not assert that a checker result proves an arbitrary property of
external network deployments.

## Standalone project

This directory has its own Lake configuration, manifest and Lean toolchain.
From this directory run `lake build` and `lake exe route-demo`.
The dependency path points to the enclosing NetKATLean package. For an
independent copy, preserve that package layout or update the path and lock
to the installed package location.

The demo checks a non-reflexive positive pair with repeated silent writes
and a negative pair with identical final packets and different snapshots.
`direct_equivalent` proves the positive source equivalence.
From the package directory, `python3 verify-route-consumer.py` builds and
runs a fresh copy using the locked dependency cache. CI exercises this
through the package consumer test.
