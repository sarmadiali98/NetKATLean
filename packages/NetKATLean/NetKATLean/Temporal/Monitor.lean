import NetKATLean.Temporal.Formula

/-! Compositional streaming evaluation of past-time predicates. -/
namespace TemporalNetKAT

variable {α : Type}

/-- Evaluate a formula at a new packet using the previous history's truth
values. The caller supplies false for every formula at the empty history. -/
def step : Formula α → (Formula α → Bool) → α → Bool
  | .atom f, _, x => f x
  | .neg a, old, x => !(step a old x)
  | .both a b, old, x => step a old x && step b old x
  | .previous a, old, _ => old a
  | .since a b, old, x => step b old x || (step a old x && old (.since a b))

/-- Newest-first history evaluation. This reference runner retains the
history to state the invariant. A finite formula needs only its subformulas'
truth values in a streaming implementation. -/
def evaluate : List α → Formula α → Bool
  | [] => fun _ => false
  | x :: xs => fun a => step a (evaluate xs) x

theorem evaluate_correct (h : List α) (a : Formula α) :
    evaluate h a = true ↔ Sat a h := by
  induction h generalizing a with
  | nil =>
    constructor
    · intro h
      cases h
    · intro h
      exact False.elim (sat_nonempty _ _ h rfl)
  | cons x xs ih =>
    induction a with
    | atom f =>
      simp [evaluate, step, Sat]
    | neg a ha =>
      simp only [evaluate, step, Bool.not_eq_true', Sat]
      simp only [← ha]
      cases he : step a (evaluate xs) x <;> simp [he, evaluate]
    | both a b ha hb =>
      change (step a (evaluate xs) x && step b (evaluate xs) x) = true ↔ _
      simpa only [Bool.and_eq_true, Sat] using and_congr ha hb
    | previous a ha =>
      change evaluate xs a = true ↔ Sat (.previous a) (x :: xs)
      rw [previous_cons]
      exact ih a
    | since a b ha hb =>
      change (step b (evaluate xs) x ||
        (step a (evaluate xs) x && evaluate xs (.since a b))) = true ↔ _
      rw [since_cons]
      simp only [Bool.or_eq_true, Bool.and_eq_true]
      exact or_congr hb (and_congr ha (ih _))

/-- Advance the truth table of formulas by one packet. This functional
representation is a specification of the streaming state. -/
def advanceTable (old : Formula α → Bool) (x : α) : Formula α → Bool :=
  fun a => step a old x

def runTable (xs : List α) : Formula α → Bool :=
  xs.foldl advanceTable (fun _ => false)

private theorem foldl_table (xs ys : List α) :
    xs.foldl advanceTable (evaluate ys) = evaluate (xs.reverse ++ ys) := by
  induction xs generalizing ys with
  | nil => rfl
  | cons x xs ih =>
    simpa [List.reverse_cons, List.append_assoc, evaluate, advanceTable] using ih (x :: ys)

theorem runTable_correct (xs : List α) (a : Formula α) :
    runTable xs a = true ↔ Sat a xs.reverse := by
  have eq : runTable xs = evaluate xs.reverse := by
    simpa [runTable, evaluate] using foldl_table xs []
  rw [eq, evaluate_correct]

end TemporalNetKAT
