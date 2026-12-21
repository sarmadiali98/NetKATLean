import NetKATLean.Temporal.IndexedUniform

/-! Explicit sharing for policies whose guard occurrences use one formula. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT

variable {d n : Nat}

theorem sharedRead_correct (a : Formula (FieldDD.Pkt d n)) (_ : Unit)
    (h : List (FieldDD.Pkt d n)) :
    value a (historyMemory a h) = true ↔ Sat a h := by
  rw [rep_value a _ _ (historyMemory_rep a h), evaluate_correct]

/-- Use a single monitor for every occurrence of the same guard. -/
def sharedCheckAt (a : Formula (FieldDD.Pkt d n))
    (p : IndexedPolicy (FieldDD.Pkt d n) Unit) (x : FieldDD.Pkt d n) : Bool :=
  checkIndexedAt a (fun _ => value a) p x

theorem sharedCheckAt_correct (a : Formula (FieldDD.Pkt d n))
    (p : IndexedPolicy (FieldDD.Pkt d n) Unit) (x : FieldDD.Pkt d n) :
    sharedCheckAt a p x = true ↔
      ∀ k, ¬ Rel (indexedSource (fun _ => a) p) [x] k := by
  unfold sharedCheckAt
  rw [checkIndexedAt_correct a (fun _ => a) (fun _ => value a) (sharedRead_correct a)]
  constructor
  · intro safe k run
    have hn := rel_nonempty _ _ _ run
    cases k with
    | nil => exact hn rfl
    | cons y ys => exact safe ⟨y, ys⟩ run
  · intro safe k
    exact safe k.toList

/-- Translate the fixed-guard syntax to the indexed frontend. -/
def sharedPolicy {α : Type} : GuardedPolicy α → IndexedPolicy α Unit
  | .guard => .guard ()
  | .update f => .update f
  | .union p q => .union (sharedPolicy p) (sharedPolicy q)
  | .seq p q => .seq (sharedPolicy p) (sharedPolicy q)
  | .star p => .star (sharedPolicy p)

theorem sharedPolicy_correct {α : Type} (a : Formula α) (p : GuardedPolicy α) :
    indexedSource (fun _ : Unit => a) (sharedPolicy p) = source a p := by
  induction p <;> simp_all [sharedPolicy, indexedSource, source]

def sharedGuardCheckAt (a : Formula (FieldDD.Pkt d n))
    (p : GuardedPolicy (FieldDD.Pkt d n)) (x : FieldDD.Pkt d n) : Bool :=
  sharedCheckAt a (sharedPolicy p) x

theorem sharedGuardCheckAt_correct (a : Formula (FieldDD.Pkt d n))
    (p : GuardedPolicy (FieldDD.Pkt d n)) (x : FieldDD.Pkt d n) :
    sharedGuardCheckAt a p x = true ↔ safeAt a p x := by
  unfold sharedGuardCheckAt safeAt sourceRel
  rw [sharedCheckAt_correct, sharedPolicy_correct]
  constructor
  · intro safe k run
    exact safe k.toList run
  · intro safe k run
    have hn := rel_nonempty _ _ _ run
    cases k with
    | nil => exact hn rfl
    | cons y ys => exact safe ⟨y, ys⟩ run

end TemporalNetKAT
