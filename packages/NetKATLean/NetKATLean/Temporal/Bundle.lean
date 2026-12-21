import NetKATLean.Temporal.Annotation

/-! Share one finite memory among a list of temporal predicates. -/
namespace TemporalNetKAT

variable {α : Type}

def bundle : List (Formula α) → Formula α
  | [] => .atom (fun _ => false)
  | a :: rest => .both a (bundle rest)

/-- A computational index into a list of formulas. -/
def Index : List (Formula α) → Type
  | [] => Empty
  | _ :: rest => Option (Index rest)

def indexed : (fs : List (Formula α)) → Index fs → Formula α
  | [], i => nomatch i
  | a :: _, none => a
  | _ :: rest, some i => indexed rest i

def readIndex : (fs : List (Formula α)) → Index fs → Memory (bundle fs) → Bool
  | [], i, _ => nomatch i
  | _ :: _, none, s => value _ s.2.1
  | _ :: rest, some i, s => readIndex rest i s.2.2

theorem historyMemory_rep (a : Formula α) (h : List α) :
    Represents a (historyMemory a h) h := by
  simpa [historyMemory, runMemory] using
    fold_rep a h.reverse [] (initial a) (initial_rep a)

theorem readIndex_rep (fs : List (Formula α)) (i : Index fs)
    (s : Memory (bundle fs)) (h : List α) (hs : Represents (bundle fs) s h) :
    readIndex fs i s = evaluate h (indexed fs i) := by
  induction fs with
  | nil => exact Empty.elim i
  | cons a rest ih =>
    change value (.both a (bundle rest)) s = _ ∧ _ at hs
    cases i with
    | none => exact rep_value _ _ _ hs.2.1
    | some i => exact ih i _ hs.2.2

theorem readIndex_correct (fs : List (Formula α)) (i : Index fs) (h : List α) :
    readIndex fs i (historyMemory (bundle fs) h) = true ↔ Sat (indexed fs i) h := by
  rw [readIndex_rep fs i _ h (historyMemory_rep _ _), evaluate_correct]

end TemporalNetKAT
