import NetKATLean.Temporal

/-! Regression for the optimized native rule disagreement. -/
namespace TemporalReview

open TemporalNetKAT DyNetKAT.NetKAT

abbrev Packet := FieldDD.Pkt 2 2

def ingress : Packet := fun i => if i = 0 then 0 else 1

def policy : Policy Packet :=
  .seq (setField 1 0) (.test (.both
    (.neg (.since (.atom (fun _ => true)) (.atom (fun p => p 0 == 1))))
    (.previous (.neg (.atom (fun p => p 1 == 1))))))

theorem noRun (k : List Packet) : ¬ Rel policy [ingress] k := by
  rintro ⟨m, hm, ⟨_, hp⟩, _⟩
  rw [setField_correct] at hm
  subst m
  exact ((previous_cons _ _ _).mp hp).2 ⟨ingress, [], rfl, rfl⟩

theorem checkerRejects : temporalCheckAt policy ingress = true := by
  apply (temporalCheckAt_correct _ _).mpr
  intro k
  exact noRun k.toList

#print axioms noRun
#print axioms checkerRejects

end TemporalReview
