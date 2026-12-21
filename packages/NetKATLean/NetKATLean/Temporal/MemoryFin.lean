import NetKATLean.Temporal.Finite
import Mathlib.Logic.Equiv.Fin.Basic

/-! A computable finite encoding of formula memory. -/
namespace TemporalNetKAT

variable {α : Type}

def width : Formula α → Nat
  | .atom _ => 2
  | .neg a | .previous a => 2 * width a
  | .both a b | .since a b => 2 * (width a * width b)

def memoryEquivFin : (a : Formula α) → Memory a ≃ Fin (width a)
  | .atom _ => finTwoEquiv.symm
  | .neg a | .previous a =>
    (Equiv.prodCongr finTwoEquiv.symm (memoryEquivFin a)).trans finProdFinEquiv
  | .both a b | .since a b =>
    (Equiv.prodCongr finTwoEquiv.symm
      (Equiv.prodCongr (memoryEquivFin a) (memoryEquivFin b))).trans
        (Equiv.trans (Equiv.prodCongr (Equiv.refl _) finProdFinEquiv) finProdFinEquiv)

theorem width_pos (a : Formula α) : 0 < width a := by
  induction a <;> simp_all [width]

end TemporalNetKAT
