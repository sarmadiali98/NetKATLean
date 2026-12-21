import Mathlib.Logic.Relation
import Mathlib.Logic.Function.Basic

/-! Relational semantics of the StacKAT core (Jacobs et al., PLDI 2025).
Values and fields are parameters. The paper uses a finite value domain and
finite headers. The semantics itself also makes sense for arbitrary types.
The stack is unbounded and its head is the top.
-/

namespace StacKAT

inductive Expr (Field Value : Type) where
  | zero
  | one
  | union (left right : Expr Field Value)
  | seq (left right : Expr Field Value)
  | star (body : Expr Field Value)
  | test (field : Field) (value : Value)
  | assign (field : Field) (value : Value)
  | push (value : Value)
  | pop (value : Value)
  deriving DecidableEq, Repr

abbrev Packet (Field Value : Type) := (Field → Value) × List Value

def denote [DecidableEq Field] :
    Expr Field Value → Packet Field Value → Packet Field Value → Prop
  | .zero, _, _ => False
  | .one, p, q => p = q
  | .union a b, p, q => denote a p q ∨ denote b p q
  | .seq a b, p, q => ∃ r, denote a p r ∧ denote b r q
  | .star a, p, q => Relation.ReflTransGen (denote a) p q
  | .test f v, p, q => p.1 f = v ∧ p = q
  | .assign f v, p, q => q = (Function.update p.1 f v, p.2)
  | .push v, p, q => q = (p.1, v :: p.2)
  | .pop v, p, q => p = (q.1, v :: q.2)

def Equivalent [DecidableEq Field] (a b : Expr Field Value) : Prop :=
  ∀ p q, denote a p q ↔ denote b p q

theorem push_pop [DecidableEq Field] (v : Value) :
    Equivalent (Expr.seq (.push v) (.pop v) : Expr Field Value) .one := by
  intro p q
  simp only [denote]
  constructor
  · rintro ⟨r, rfl, h⟩
    have h1 := congrArg (fun x : Packet Field Value => x.1) h
    have h2 := congrArg (fun x : Packet Field Value => x.2) h
    exact Prod.ext h1 (List.cons.inj h2).2
  · intro h
    subst q
    exact ⟨(p.1, v :: p.2), rfl, rfl⟩

theorem push_pop_different [DecidableEq Field] {v w : Value} (h : v ≠ w) :
    Equivalent (Expr.seq (.push v) (.pop w) : Expr Field Value) .zero := by
  intro p q
  simp only [denote, iff_false]
  rintro ⟨r, rfl, hr⟩
  exact h (List.cons.inj (congrArg Prod.snd hr)).1

theorem pop_push [DecidableEq Field] (v : Value) (p q : Packet Field Value) :
    denote (Expr.seq (.pop v) (.push v)) p q ↔
      p = q ∧ ∃ s, p.2 = v :: s := by
  simp only [denote]
  constructor
  · rintro ⟨r, hp, hq⟩
    subst q
    exact ⟨hp, r.2, congrArg Prod.snd hp⟩
  · rintro ⟨rfl, s, hs⟩
    exact ⟨(p.1, s), Prod.ext rfl hs, Prod.ext rfl hs⟩

theorem star_unfold_left [DecidableEq Field] (a : Expr Field Value)
    (p q : Packet Field Value) :
    denote (.star a) p q ↔
      p = q ∨ ∃ r, denote a p r ∧ denote (.star a) r q := by
  change Relation.ReflTransGen (denote a) p q ↔ _
  constructor
  · intro h
    exact Relation.ReflTransGen.cases_head h
  · rintro (rfl | ⟨r, hpr, hrq⟩)
    · exact .refl
    · exact Relation.ReflTransGen.head hpr hrq

end StacKAT
