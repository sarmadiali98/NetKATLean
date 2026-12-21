import NetKATLean.Temporal.Since

/-! Source predicates over nonempty packet histories, newest first. -/
namespace TemporalNetKAT

variable {α : Type}

/-- Since over predicates on history suffixes. -/
inductive SinceAt (a b : List α → Prop) : List α → Prop where
  | now {x xs} : b (x :: xs) → SinceAt a b (x :: xs)
  | earlier {x xs} : a (x :: xs) → SinceAt a b xs → SinceAt a b (x :: xs)

/-- Past-time predicates from Temporal NetKAT. Atoms inspect the current
packet. Derived operators such as ever can be expressed using since. -/
inductive Formula (α : Type) where
  | atom (test : α → Bool)
  | neg (a : Formula α)
  | both (a b : Formula α)
  | previous (a : Formula α)
  | since (a b : Formula α)

/-- Source truth on a history. The empty list represents the absence of a
previous history and satisfies no formula. -/
def Sat : Formula α → List α → Prop
  | .atom f, h => ∃ x xs, h = x :: xs ∧ f x = true
  | .neg a, h => h ≠ [] ∧ ¬ Sat a h
  | .both a b, h => Sat a h ∧ Sat b h
  | .previous a, h => ∃ x xs, h = x :: xs ∧ Sat a xs
  | .since a b, h => SinceAt (Sat a) (Sat b) h

theorem sat_nonempty (a : Formula α) (h : List α) : Sat a h → h ≠ [] := by
  induction a generalizing h with
  | atom f =>
    rintro ⟨x, xs, rfl, _⟩
    exact List.cons_ne_nil _ _
  | neg a ih => exact And.left
  | both a b ia ib => exact fun h => ia _ h.1
  | previous a ih =>
    rintro ⟨x, xs, rfl, _⟩
    exact List.cons_ne_nil _ _
  | since a b ia ib =>
    intro h'
    cases h' <;> exact List.cons_ne_nil _ _

theorem previous_initial (a : Formula α) (x : α) :
    ¬ Sat (.previous a) [x] := by
  rintro ⟨y, ys, eq, h⟩
  have tailEq : ys = [] := (List.cons.inj eq).2.symm
  exact sat_nonempty a ys h tailEq

theorem previous_cons (a : Formula α) (x : α) (xs : List α) :
    Sat (.previous a) (x :: xs) ↔ Sat a xs := by
  constructor
  · rintro ⟨y, ys, eq, h⟩
    exact (List.cons.inj eq).2 ▸ h
  · intro h
    exact ⟨x, xs, rfl, h⟩

theorem since_initial (a b : Formula α) (x : α) :
    Sat (.since a b) [x] ↔ Sat b [x] := by
  constructor
  · intro h
    cases h with
    | now h => exact h
    | earlier _ h =>
      cases h
  · exact SinceAt.now

theorem since_cons (a b : Formula α) (x : α) (xs : List α) :
    Sat (.since a b) (x :: xs) ↔
      Sat b (x :: xs) ∨ (Sat a (x :: xs) ∧ Sat (.since a b) xs) := by
  constructor
  · intro h
    cases h with
    | now h => exact Or.inl h
    | earlier ha hs => exact Or.inr ⟨ha, hs⟩
  · intro h
    exact h.elim SinceAt.now (fun h => SinceAt.earlier h.1 h.2)

end TemporalNetKAT
