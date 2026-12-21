import NetKATLean.Temporal.Frontend

/-! Verify a temporal postcondition on every successful execution. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT

variable {d n : Nat}

def assertionCheck (p : Policy (FieldDD.Pkt d n)) (a : Formula (FieldDD.Pkt d n))
    (x : FieldDD.Pkt d n) : Bool :=
  temporalCheckAt (.seq p (.test (.neg a))) x

theorem assertionCheck_correct (p : Policy (FieldDD.Pkt d n))
    (a : Formula (FieldDD.Pkt d n)) (x : FieldDD.Pkt d n) :
    assertionCheck p a x = true ↔
      ∀ h, Rel p [x] h → Sat a h := by
  classical
  rw [assertionCheck, temporalCheckAt_correct]
  constructor
  · intro safe h run
    by_contra bad
    have hn := rel_nonempty p [x] h run
    cases h with
    | nil => exact (hn rfl).elim
    | cons y ys =>
      exact safe ⟨y, ys⟩ ⟨y :: ys, run, ⟨List.cons_ne_nil _ _, bad⟩, rfl⟩
  · intro valid h run
    obtain ⟨m, hp, ha, he⟩ := run
    change Sat (.neg a) m at ha
    exact ha.2 (valid _ hp)

end TemporalNetKAT
