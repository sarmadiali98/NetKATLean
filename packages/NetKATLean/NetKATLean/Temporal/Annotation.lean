import NetKATLean.Temporal.Finite
import NetKATLean.Temporal.Policy

/-! Encode source histories with the finite monitor state at each position.
The state at a position summarizes the suffix starting at that position. -/
namespace TemporalNetKAT

variable {α : Type}

/-- State after reading a newest-first history in execution order. -/
def historyMemory (a : Formula α) (h : List α) : Memory a :=
  runMemory a h.reverse

theorem historyMemory_cons (a : Formula α) (x : α) (xs : List α) :
    historyMemory a (x :: xs) = tick a (historyMemory a xs) x := by
  simp [historyMemory, runMemory, List.reverse_cons, List.foldl_append]

theorem historyMemory_correct (a : Formula α) (h : List α) :
    value a (historyMemory a h) = true ↔ Sat a h := by
  simpa [historyMemory] using runMemory_correct a h.reverse

/-- Annotate every packet with the memory valid at that history suffix. -/
def annotate (a : Formula α) : List α → List (α × Memory a)
  | [] => []
  | x :: xs => (x, historyMemory a (x :: xs)) :: annotate a xs

theorem annotate_project (a : Formula α) (h : List α) :
    (annotate a h).map Prod.fst = h := by
  induction h with
  | nil => rfl
  | cons x xs ih => simp [annotate, ih]

theorem annotate_update (a : Formula α) (f : α → α) (x : α) (xs : List α) :
    annotate a (f x :: x :: xs) =
      (f x, tick a (historyMemory a (x :: xs)) (f x)) :: annotate a (x :: xs) := by
  rw [annotate, historyMemory_cons]

theorem annotate_test (a : Formula α) (x : α) (xs : List α) :
    ((annotate a (x :: xs)).head?.map (fun p => value a p.2)) = some true ↔
      Sat a (x :: xs) := by
  simpa [annotate] using historyMemory_correct a (x :: xs)

/-- Lift an update to packets carrying the monitor memory. The new state
reads the updated packet, matching the source update semantics. -/
def trackedUpdate (a : Formula α) (f : α → α) :
    α × Memory a → α × Memory a :=
  fun p => (f p.1, tick a p.2 (f p.1))

theorem trackedUpdate_correct (a : Formula α) (f : α → α)
    (x : α) (xs k : List α) :
    Rel (.update (trackedUpdate a f)) (annotate a (x :: xs)) (annotate a k) ↔
      Rel (.update f) (x :: xs) k := by
  have eq : trackedUpdate a f (x, historyMemory a (x :: xs)) ::
      annotate a (x :: xs) = annotate a (f x :: x :: xs) := by
    rw [annotate_update]
    rfl
  constructor
  · intro hr
    have out := (update_cons (trackedUpdate a f) _ _ _).mp hr
    change annotate a k = trackedUpdate a f (x, historyMemory a (x :: xs)) :: annotate a (x :: xs) at out
    rw [eq] at out
    have projected := congrArg (List.map Prod.fst) out
    apply (update_cons f x xs k).mpr
    simpa [annotate_project] using projected
  · intro hr
    have out := (update_cons f x xs k).mp hr
    subst k
    apply (update_cons (trackedUpdate a f) _ _ _).mpr
    exact eq.symm

theorem trackedTest_correct (a : Formula α) (x : α) (xs : List α) :
    Sat (.atom (fun p : α × Memory a => value a p.2))
        (annotate a (x :: xs)) ↔ Sat a (x :: xs) := by
  simpa [Sat, annotate] using historyMemory_correct a (x :: xs)

end TemporalNetKAT
