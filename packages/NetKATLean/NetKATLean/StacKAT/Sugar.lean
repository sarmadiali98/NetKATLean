import NetKATLean.StacKAT.Semantics

/-! Finite-domain derived operations from Section 2.1 of StacKAT. -/
namespace StacKAT

variable {F V : Type} [DecidableEq F]

def sumOver : List V → (V → Expr F V) → Expr F V
  | [], _ => .zero
  | v :: vs, f => .union (f v) (sumOver vs f)

theorem denote_sumOver (vs : List V) (f : V → Expr F V) (p q : Packet F V) :
    denote (sumOver vs f) p q ↔ ∃ v ∈ vs, denote (f v) p q := by
  induction vs with
  | nil => simp [sumOver, denote]
  | cons v vs ih => simp [sumOver, denote, ih, exists_eq_or_imp]

def pushField (values : List V) (f : F) : Expr F V :=
  sumOver values fun v => .seq (.test f v) (.push v)

def popField (values : List V) (f : F) : Expr F V :=
  sumOver values fun v => .seq (.pop v) (.assign f v)

theorem pushField_correct (values : List V) (complete : ∀ v, v ∈ values)
    (f : F) (p q : Packet F V) :
    denote (pushField values f) p q ↔ q = (p.1, p.1 f :: p.2) := by
  rw [pushField, denote_sumOver]
  constructor
  · rintro ⟨v, _, r, ⟨hv, hp⟩, hq⟩
    subst r
    subst v
    exact hq
  · intro h
    exact ⟨p.1 f, complete _, p, ⟨rfl,rfl⟩, h⟩

theorem popField_correct (values : List V) (complete : ∀ v, v ∈ values)
    (f : F) (p q : Packet F V) :
    denote (popField values f) p q ↔
      ∃ v s, p.2 = v :: s ∧ q = (Function.update p.1 f v, s) := by
  rw [popField, denote_sumOver]
  constructor
  · rintro ⟨v, _, r, hp, hq⟩
    change p = (r.1, v :: r.2) at hp
    subst p
    exact ⟨v, r.2, rfl, hq⟩
  · rintro ⟨v, s, hs, hq⟩
    exact ⟨v, complete _, (p.1,s), Prod.ext rfl hs, hq⟩

end StacKAT
