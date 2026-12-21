/-! A finite-state monitor for a past-time since predicate on snapshots. -/
namespace TemporalNetKAT

variable {α : Type}

/-- Histories here are newest first. Since includes the current snapshot. -/
inductive Since (p q : α → Bool) : List α → Prop where
  | now {x xs} : q x = true → Since p q (x :: xs)
  | earlier {x xs} : p x = true → Since p q xs → Since p q (x :: xs)

/-- Update the truth of since when a new snapshot is observed. -/
def advance (p q : α → Bool) (seen : Bool) (x : α) : Bool :=
  q x || (p x && seen)

/-- Evaluate newest-first snapshots directly. -/
def scan (p q : α → Bool) : List α → Bool
  | [] => false
  | x :: xs => advance p q (scan p q xs) x

theorem scan_correct (p q : α → Bool) (xs : List α) :
    scan p q xs = true ↔ Since p q xs := by
  induction xs with
  | nil =>
    constructor
    · intro h
      cases h
    · intro h
      cases h
  | cons x xs ih =>
    simp only [scan, advance, Bool.or_eq_true, Bool.and_eq_true, ih]
    constructor
    · intro h
      exact h.elim Since.now (fun hp => Since.earlier hp.1 hp.2)
    · intro h
      cases h with
      | now h => exact Or.inl h
      | earlier hp hs => exact Or.inr ⟨hp, hs⟩

/-- Process snapshots in execution order, retaining one bit of state. -/
def run (p q : α → Bool) (xs : List α) : Bool :=
  xs.foldl (advance p q) false

theorem run_snoc (p q : α → Bool) (xs : List α) (x : α) :
    run p q (xs ++ [x]) = advance p q (run p q xs) x := by
  simp [run, List.foldl_append]

private theorem foldl_scan (p q : α → Bool) (xs ys : List α) :
    xs.foldl (advance p q) (scan p q ys) = scan p q (xs.reverse ++ ys) := by
  induction xs generalizing ys with
  | nil => rfl
  | cons x xs ih =>
    simpa [List.reverse_cons, List.append_assoc, scan] using ih (x :: ys)

theorem run_eq_scan (p q : α → Bool) (xs : List α) :
    run p q xs = scan p q xs.reverse := by
  simpa [run, scan] using foldl_scan p q xs []

theorem run_correct (p q : α → Bool) (xs : List α) :
    run p q xs = true ↔ Since p q xs.reverse := by
  rw [run_eq_scan, scan_correct]

end TemporalNetKAT
