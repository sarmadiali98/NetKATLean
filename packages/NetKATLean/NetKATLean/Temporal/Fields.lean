import NetKATLean.Temporal.Assertions

/-! Field assignment syntax for uniform packets. -/
namespace TemporalNetKAT

open KATLean KATLean.Native
open DyNetKAT.NetKAT

variable {d n : Nat}

def setField (f : Fin d) (v : Fin n) : Policy (FieldDD.Pkt d n) :=
  .update (fun p => Function.update p f v)

theorem setField_correct (f : Fin d) (v : Fin n)
    (x : FieldDD.Pkt d n) (xs k : List (FieldDD.Pkt d n)) :
    Rel (setField f v) (x :: xs) k ↔ k = Function.update x f v :: x :: xs :=
  update_cons _ _ _ _

end TemporalNetKAT
