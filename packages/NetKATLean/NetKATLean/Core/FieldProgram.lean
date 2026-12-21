import NetKATLean.Core.FieldRelation

/-! Compile repeated operations on one field into a single relation.
This covers the local test/write sequences used by Flip. -/
namespace DyNetKAT.NetKAT.SPP.FieldProgram
open FieldDD (Pkt)

inductive Program (n : Nat) where
  | zero
  | one
  | test (v : Fin n)
  | assign (v : Fin n)
  | union (a b : Program n)
  | seq (a b : Program n)

def relation : Program n → Fin n → Fin n → Bool
  | .zero, _, _ => false
  | .one, x, y => x == y
  | .test v, x, y => (x == v) && (x == y)
  | .assign v, _, y => y == v
  | .union a b, x, y => relation a x y || relation b x y
  | .seq a b, x, y => (List.finRange n).any fun z => relation a x z && relation b z y

def emit (f : Fin d) : Program n → NetKAT (FieldDD.schema d n)
  | .zero => .drop
  | .one => .id
  | .test v => NetKAT.fieldTestFor f v
  | .assign v => .assign1 f v
  | .union a b => .union (emit f a) (emit f b)
  | .seq a b => .seq (emit f a) (emit f b)

private theorem spec_iff (f : Fin d) (r : Fin n → Fin n → Bool) (x y : Pkt d n) :
    fieldSpec f r x y ↔ r (x f) (y f) = true ∧ ∀ i, i ≠ f → x i = y i := by
  constructor
  · intro h
    exact ⟨by simpa [fieldSpec] using h f,
      fun i hi => by simpa [fieldSpec, hi] using h i⟩
  · rintro ⟨h,he⟩ i
    by_cases e : i = f
    · subst i; simpa
    · simpa [e] using he i e

private theorem compose_spec (f : Fin d) (r s : Fin n → Fin n → Bool)
    (x y : Pkt d n) :
    fieldSpec f (fun a c => (List.finRange n).any
      (fun b => r a b && s b c)) x y ↔
      ∃ z, fieldSpec f r x z ∧ fieldSpec f s z y := by
  simp only [spec_iff, List.any_eq_true, List.mem_finRange, true_and,
    Bool.and_eq_true]
  constructor
  · rintro ⟨⟨v,hv,hv'⟩,he⟩
    refine ⟨Function.update x f v, ⟨?_,?_⟩, ⟨?_,?_⟩⟩
    · simpa using hv
    · intro i hi; simp [Function.update_of_ne hi]
    · simpa using hv'
    · intro i hi; simpa [Function.update_of_ne hi] using he i hi
  · rintro ⟨z,⟨hr,he⟩,⟨hs,he'⟩⟩
    exact ⟨⟨z f,hr,hs⟩,fun i hi => (he i hi).trans (he' i hi)⟩

theorem emit_correct (f : Fin d) (p : Program n) (x y : Pkt d n) :
    Semantics (emit f p) x y ↔ fieldSpec f (relation p) x y := by
  induction p generalizing x y with
  | zero => simp [emit, Semantics, spec_iff, relation]
  | one =>
    simp only [emit, Semantics, spec_iff, relation, beq_iff_eq]
    constructor
    · intro h; subst y; exact ⟨rfl,fun _ _ => rfl⟩
    · rintro ⟨h,he⟩
      funext i
      by_cases e : i = f
      · subst i; exact h
      · exact he i e
  | test v =>
    simp only [emit, NetKAT.fieldTestFor, Semantics, Predicate.holds,
      Predicate.eval, spec_iff, relation, Bool.and_eq_true, beq_iff_eq]
    change (decide (x f = v) = true ∧ x = y) ↔ _
    simp only [decide_eq_true_eq]
    constructor
    · rintro ⟨h,rfl⟩; exact ⟨⟨h,rfl⟩,fun _ _ => rfl⟩
    · rintro ⟨⟨h,he⟩,ho⟩
      exact ⟨h,funext fun i => if hi : i = f then hi ▸ he else ho i hi⟩
  | assign v =>
    change y = Function.update x f v ↔ _
    simp only [spec_iff, relation, beq_iff_eq]
    constructor
    · rintro rfl
      exact ⟨by simp,fun i hi => by simp [Function.update_of_ne hi]⟩
    · rintro ⟨h,he⟩
      funext i
      by_cases hi : i = f
      · subst i; simpa using h
      · simpa [Function.update_of_ne hi] using (he i hi).symm
  | union a b ia ib =>
    simp only [emit, Semantics, ia, ib, spec_iff, relation, Bool.or_eq_true]
    tauto
  | seq a b ia ib =>
    change (∃ z, Semantics (emit f a) x z ∧ Semantics (emit f b) z y) ↔ _
    simp only [ia, ib]
    exact (compose_spec f (relation a) (relation b) x y).symm

/-- Compile the local relation directly, avoiding intermediate packet diagrams. -/
def compile (f : Fin d) (p : Program n) :
    M n (Cert (Semantics (emit f p))) := do
  let t ← fieldRelation d f (relation p)
  return ⟨t.val,by
    rw [t.property]
    funext x y
    exact propext (emit_correct f p x y).symm⟩

end DyNetKAT.NetKAT.SPP.FieldProgram
