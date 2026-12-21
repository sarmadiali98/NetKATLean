import NetKATLean.Core.SingletonProduct

open DyNetKAT.NetKAT.SPP
open DyNetKAT.NetKAT

example (b : D 2 1) :
    (trySingletonProduct (unitD 1) b (times 0)).isSome = true := by
  unfold trySingletonProduct
  split
  · rfl
  · rename_i h
    exact False.elim (h (by intro i; rfl))

example (b : D 2 1) :
    (trySingletonProduct (zero 1) b (times 0)).isSome = false := by
  unfold trySingletonProduct
  split
  · rename_i h
    have e := h (0 : Fin 2)
    contradiction
  · rfl

private def product (b : D 2 1) :=
  ((singletonProduct (unitD 1) b (fun i => i) (fun _ => unitD 0)
    (by intro i; rfl) (times 0)).run {}).1

example (b : D 2 1) (x y : FieldDD.Pkt 1 2) :
    eval 1 (product b).val x y ↔ op true (eval 1 (unitD 1)) (eval 1 b) x y := by
  rw [(product b).property]
