import NetKATLean.Temporal

open TemporalNetKAT DyNetKAT.NetKAT

private def atomZero : Formula (FieldDD.Pkt 1 2) :=
  .atom (fun p => p 0 == 0)
private def twice : GuardedPolicy (FieldDD.Pkt 1 2) := .seq .guard .guard
private def start : FieldDD.Pkt 1 2 := fun _ => 0

#guard !sharedGuardCheckAt atomZero twice start
#guard sharedGuardCheckAt (.previous atomZero) twice start

example (a : Formula (FieldDD.Pkt 1 2)) (p : GuardedPolicy (FieldDD.Pkt 1 2))
    (x : FieldDD.Pkt 1 2) :
    sharedGuardCheckAt a p x = true ↔ safeAt a p x :=
  sharedGuardCheckAt_correct a p x

#print axioms TemporalNetKAT.sharedGuardCheckAt_correct
