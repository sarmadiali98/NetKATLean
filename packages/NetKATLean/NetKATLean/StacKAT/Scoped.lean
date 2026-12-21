import NetKATLean.StacKAT.ValueMap
import NetKATLean.StacKAT.Sugar

/-! Well-bracketed field saves and restores. The underlying stack is unbounded.
The scoped language ensures that each saved value is restored before leaving
its scope, including across finite iterations. -/
namespace StacKAT

variable {F V : Type} [DecidableEq F] [DecidableEq V]

inductive Scoped (F V : Type) where
  | base (a : Local F V)
  | union (a b : Scoped F V)
  | seq (a b : Scoped F V)
  | star (a : Scoped F V)
  | save (f : F) (a : Scoped F V)

namespace Scoped

def embed (values : List V) : Scoped F V → Expr F V
  | .base a => a.embed
  | .union a b => .union (embed values a) (embed values b)
  | .seq a b => .seq (embed values a) (embed values b)
  | .star a => .star (embed values a)
  | .save f a => .seq (pushField values f) (.seq (embed values a) (popField values f))

def restore (values : List V) (f : F) (a : Local F V) : Local F V :=
  match values with
  | [] => .zero
  | v :: vs => .union (.seq (.test f v) (.seq a (.assign f v))) (restore vs f a)

def erase (values : List V) : Scoped F V → Local F V
  | .base a => a
  | .union a b => .union (erase values a) (erase values b)
  | .seq a b => .seq (erase values a) (erase values b)
  | .star a => .star (erase values a)
  | .save f a => restore values f (erase values a)

omit [DecidableEq V] in
private theorem restore_correct (values : List V) (f : F) (a : Local F V)
    (p q : Packet F V) :
    denote (restore values f a).embed p q ↔
      ∃ v ∈ values, p.1 f = v ∧ ∃ r, denote a.embed p r ∧
        q = (Function.update r.1 f v, r.2) := by
  induction values with
  | nil => simp [restore, Local.embed, denote]
  | cons v vs ih =>
    simp only [restore, Local.embed, denote, ih, List.mem_cons, exists_eq_or_imp]
    simp [eq_comm, and_assoc]

omit [DecidableEq V] in
private theorem save_local (values : List V) (complete : ∀ v, v ∈ values)
    (f : F) (a : Local F V) (p q : Packet F V) :
    denote (.seq (pushField values f) (.seq a.embed (popField values f))) p q ↔
      denote (restore values f a).embed p q := by
  rw [restore_correct]
  simp only [denote, pushField_correct _ complete, popField_correct _ complete]
  rcases p with ⟨x,s⟩
  rcases q with ⟨y,t⟩
  constructor
  · rintro ⟨_, rfl, ⟨z,u⟩, ha, v, tail, hs, hq⟩
    have hu := (Local.stack_frame a x z (x f :: s) u).mp ha
    obtain ⟨ha0, hu⟩ := hu
    subst u
    have hv : v = x f := (List.cons.inj hs).1.symm
    have ht : tail = s := (List.cons.inj hs).2.symm
    subst v
    subst tail
    exact ⟨x f, complete _, rfl, (z,s),
      (Local.stack_frame a x z s s).mpr ⟨ha0, rfl⟩, hq⟩
  · rintro ⟨v, _, hv, ⟨z,u⟩, ha, hq⟩
    obtain ⟨ha0, hu⟩ := (Local.stack_frame a x z s u).mp ha
    subst u
    subst v
    exact ⟨(x, x f :: s), rfl, (z, x f :: s),
      (Local.stack_frame a x z _ _).mpr ⟨ha0, rfl⟩,
      x f, s, rfl, hq⟩

omit [DecidableEq V] in
theorem erase_correct (values : List V) (complete : ∀ v, v ∈ values)
    (a : Scoped F V) : Equivalent (embed values a) (erase values a).embed := by
  induction a with
  | base a => exact fun _ _ => Iff.rfl
  | union a b ia ib =>
    intro p q
    exact or_congr (ia p q) (ib p q)
  | seq a b ia ib =>
    intro p q
    change (∃ r, denote (embed values a) p r ∧ denote (embed values b) r q) ↔ _
    change (∃ r, denote (embed values a) p r ∧ denote (embed values b) r q) ↔
      ∃ r, denote (erase values a).embed p r ∧ denote (erase values b).embed r q
    exact exists_congr fun r => and_congr (ia p r) (ib r q)
  | star a ia =>
    intro p q
    change Relation.ReflTransGen (denote (embed values a)) p q ↔
      Relation.ReflTransGen (denote (erase values a).embed) p q
    have eq : denote (embed values a) = denote (erase values a).embed := by
      funext x y
      exact propext (ia x y)
    rw [eq]
  | save f a ia =>
    intro p q
    change (∃ r, denote (pushField values f) p r ∧
      ∃ s, denote (embed values a) r s ∧ denote (popField values f) s q) ↔ _
    simp only [ia _ _]
    exact save_local values complete f (erase values a) p q

def check (a b : Scoped (Fin d) (Fin n)) : Bool :=
  Local.check (erase (List.finRange n) a) (erase (List.finRange n) b)

theorem check_correct (a b : Scoped (Fin d) (Fin n)) :
    check a b = true ↔ Equivalent (embed (List.finRange n) a) (embed (List.finRange n) b) := by
  rw [check, Local.check_correct]
  have ha := erase_correct (List.finRange n) (by intro v; simp) a
  have hb := erase_correct (List.finRange n) (by intro v; simp) b
  constructor
  · intro h p q
    exact (ha p q).trans ((h p q).trans (hb p q).symm)
  · intro h p q
    exact (ha p q).symm.trans ((h p q).trans (hb p q))

end Scoped
end StacKAT
