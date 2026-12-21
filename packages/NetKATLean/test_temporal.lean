import NetKATLean.Temporal

open TemporalNetKAT

private def firewall (x : Nat) := x == 1
private def allowed (x : Nat) := x != 2

-- Since includes the latest snapshot and requires allowed thereafter.
#guard run allowed firewall [0, 1, 0] == true
#guard run allowed firewall [1, 2, 0] == false
#guard run allowed firewall [2, 1] == true
#guard run allowed firewall [] == false
#guard run (fun _ : Nat => true) firewall [1, 2, 0] == true

example (xs : List Nat) :
    run allowed firewall xs = true ↔ Since allowed firewall xs.reverse :=
  run_correct _ _ _

example (xs : List Nat) (x : Nat) :
    run allowed firewall (xs ++ [x]) =
      advance allowed firewall (run allowed firewall xs) x :=
  run_snoc _ _ _ _

#print axioms TemporalNetKAT.run_correct

-- Source semantics records even an unchanged update.
example (x : Nat) : Rel (.update id) [x] [x, x] :=
  (update_cons id x [] _).mpr rfl

example (x : Nat) : ¬ Sat (.previous (.atom (fun _ : Nat => true))) [x] :=
  previous_initial _ _

example (x : Nat) :
    Rel (.seq (.update id) (.test (.previous (.atom (fun _ : Nat => true)))))
      [x] [x, x] := by
  apply (update_previous id _ x []).mpr
  exact ⟨x, [], rfl, rfl⟩

example (a b : Formula Nat) (x : Nat) (xs : List Nat) :
    Sat (.since a b) (x :: xs) ↔
      Sat b (x :: xs) ∨ (Sat a (x :: xs) ∧ Sat (.since a b) xs) :=
  since_cons _ _ _ _

private def isFirewall : Formula Nat := .atom firewall
private def everFirewall : Formula Nat := .since (.atom (fun _ => true)) isFirewall

#guard runTable [0, 1, 0] everFirewall
#guard !runTable [0, 0] everFirewall
#guard !runTable [1] (.previous isFirewall)
#guard runTable [1, 0] (.previous isFirewall)
#guard !runTable [1, 0, 0] (.previous isFirewall)
#guard runTable [1, 0] (.both everFirewall (.neg isFirewall))
#guard !runTable [] (.neg isFirewall)

example (xs : List Nat) (a : Formula Nat) :
    runTable xs a = true ↔ Sat a xs.reverse :=
  runTable_correct _ _

#print axioms TemporalNetKAT.runTable_correct

#guard value everFirewall (runMemory everFirewall [0, 1, 0])
#guard !value everFirewall (runMemory everFirewall [0, 0])
#guard !value (.previous isFirewall) (runMemory (.previous isFirewall) [1])
#guard value (.previous isFirewall) (runMemory (.previous isFirewall) [1, 0])
#guard value (.both everFirewall (.neg isFirewall))
  (runMemory (.both everFirewall (.neg isFirewall)) [1, 0])

example (a : Formula Nat) (xs : List Nat) :
    value a (runMemory a xs) = true ↔ Sat a xs.reverse :=
  runMemory_correct _ _

#print axioms TemporalNetKAT.runMemory_correct

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

example {s : PacketSchema} (f : s.Field) (v : s.Value f)
    (h k : History s.Packet) :
    (denote (fieldUpdate f v)).holds h k ↔
      Rel (.update (s.model.update f v)) h.toList k.toList :=
  fieldUpdate_correct _ _ _ _

#check TemporalNetKAT.compile_correct
#print axioms TemporalNetKAT.compile_correct

example (a : Formula Nat) (f : Nat → Nat) (x : Nat) (xs k : List Nat) :
    Rel (.update (trackedUpdate a f)) (annotate a (x :: xs)) (annotate a k) ↔
      Rel (.update f) (x :: xs) k :=
  trackedUpdate_correct _ _ _ _ _

example (a : Formula Nat) (x : Nat) (xs : List Nat) :
    Sat (.atom (fun p : Nat × Memory a => value a p.2)) (annotate a (x :: xs)) ↔
      Sat a (x :: xs) :=
  trackedTest_correct _ _ _

open KATLean KATLean.Native

private def wasOne : Formula (FieldDD.Pkt 1 2) :=
  .previous (.atom (fun p => p 0 == 1))

private def setOne : FieldDD.Pkt 1 2 → FieldDD.Pkt 1 2 :=
  fun _ => fun _ => 1

private def previousQuery : GuardedPolicy (FieldDD.Pkt 1 2) :=
  .seq (.update setOne) .guard

-- The guard succeeds exactly when the input packet was one.
#guard checkAt wasOne previousQuery (fun _ => 0)
#guard !checkAt wasOne previousQuery (fun _ => 1)
#guard checkAt wasOne .guard (fun _ => 1)

example (x : FieldDD.Pkt 1 2) :
    checkAt wasOne previousQuery x = true ↔ safeAt wasOne previousQuery x :=
  checkAt_correct _ _ _

#print axioms TemporalNetKAT.checkAt_correct
