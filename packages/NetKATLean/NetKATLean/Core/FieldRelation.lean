import NetKATLean.Core.SPP

/-! Experimental compilation of a relation confined to one field.
The caller can compute a small field relation once and reuse its diagram
for repeated local operations. The active compiler remains unchanged. -/
namespace DyNetKAT.NetKAT.SPP
open FieldDD (Pkt)

def fieldSpec (f : Fin k) (r : Fin n → Fin n → Bool) (x y : Pkt k n) : Prop :=
  ∀ i, if i = f then r (x i) (y i) = true else x i = y i

private def headRelation (r : Fin n → Fin n → Bool) :
    M n (Cert (fun x y : Pkt (k+1) n =>
      r (x 0) (y 0) = true ∧ Fin.tail x = Fin.tail y)) := do
  buildRows (fun x y : Pkt (k+1) n => r (x 0) (y 0) = true ∧ Fin.tail x = Fin.tail y)
    (fun i => i) (by intro i j h; change i = j at h; subst j; intros; rfl)
    (fun i => do
      let t ← sparse (fun j (x y : Pkt k n) => r i j = true ∧ x = y)
        (fun j => do
          if h : r i j = true then
            return ⟨unitD k,by funext x y; simp [unit_correct, h]⟩
          else
            return ⟨zero k,by funext x y; simp [h]⟩)
        (List.finRange n)
      return ⟨t.val,by
        intro j x y
        rw [t.property]
        simp⟩)

/-- Compile a finite Boolean relation on one field and preserve all others. -/
def fieldRelation : (k : Nat) → (f : Fin k) → (r : Fin n → Fin n → Bool) →
    M n (Cert (fieldSpec f r))
  | 0, f, _ => Fin.elim0 f
  | k+1, f, r => Fin.cases
      (do
        let t ← headRelation (k := k) r
        return ⟨t.val,by
          rw [t.property]
          funext x y
          apply propext
          simp [fieldSpec, Fin.forall_fin_succ, Fin.tail, funext_iff]⟩)
      (fun f => do
        let t ← fieldRelation k f r
        let u ← liftField t.val
        return ⟨u.val,by
          rw [u.property, t.property]
          funext x y
          apply propext
          simp [fieldSpec, Fin.forall_fin_succ, Fin.tail, Ne.symm (Fin.succ_ne_zero f)]⟩) f

end DyNetKAT.NetKAT.SPP
