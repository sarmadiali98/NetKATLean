import Mathlib.Logic.Relation
import NetKATLean.Temporal.Formula

/-! Relational source semantics with an implicit snapshot on update. -/
namespace TemporalNetKAT

variable {α : Type}

/-- The update parameter abstracts a packet field assignment. There is no
explicit dup in this language. Restrict updates to field assignments when
instantiating the Temporal NetKAT fragment. -/
inductive Policy (α : Type) where
  | test (a : Formula α)
  | update (f : α → α)
  | union (p q : Policy α)
  | seq (p q : Policy α)
  | star (p : Policy α)

/-- Histories are newest first. An update pushes the updated packet even
when its value is unchanged. Tests preserve the entire history. -/
def Rel : Policy α → List α → List α → Prop
  | .test a, h, k => Sat a h ∧ k = h
  | .update f, h, k => ∃ x xs, h = x :: xs ∧ k = f x :: h
  | .union p q, h, k => Rel p h k ∨ Rel q h k
  | .seq p q, h, k => ∃ m, Rel p h m ∧ Rel q m k
  | .star p, h, k => h ≠ [] ∧ Relation.ReflTransGen (Rel p) h k

def one : Policy α := .test (.atom (fun _ => true))
def zero : Policy α := .test (.atom (fun _ => false))

theorem update_cons (f : α → α) (x : α) (xs k : List α) :
    Rel (.update f) (x :: xs) k ↔ k = f x :: x :: xs := by
  constructor
  · rintro ⟨y, ys, eq, out⟩
    obtain ⟨rfl, rfl⟩ := List.cons.inj eq
    exact out
  · intro h
    exact ⟨x, xs, rfl, h⟩

theorem update_previous (f : α → α) (a : Formula α)
    (x : α) (xs : List α) :
    Rel (.seq (.update f) (.test (.previous a))) (x :: xs) (f x :: x :: xs) ↔
      Sat a (x :: xs) := by
  constructor
  · rintro ⟨m, hm, ha, _⟩
    have eq := (update_cons f x xs m).mp hm
    subst m
    exact (previous_cons a (f x) (x :: xs)).mp ha
  · intro ha
    exact ⟨_, (update_cons f x xs _).mpr rfl,
      (previous_cons a (f x) (x :: xs)).mpr ha, rfl⟩

end TemporalNetKAT
