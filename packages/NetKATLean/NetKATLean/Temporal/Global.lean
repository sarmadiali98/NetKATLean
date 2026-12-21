import NetKATLean.Temporal.Equivalence
import NetKATLean.Temporal.Fields

/-! Quantify over the finite ingress packet space. -/
namespace TemporalNetKAT

open KATLean KATLean.Native
open DyNetKAT.NetKAT

variable {d n : Nat}

/-- Check a postcondition from every singleton ingress history. -/
def assertionAll (p : Policy (FieldDD.Pkt d n)) (a : Formula (FieldDD.Pkt d n)) : Bool :=
  (packetList n d).all (assertionCheck p a)

theorem assertionAll_correct (p : Policy (FieldDD.Pkt d n)) (a : Formula (FieldDD.Pkt d n)) :
    assertionAll p a = true ↔ ∀ x h, Rel p [x] h → Sat a h := by
  simp only [assertionAll, List.all_eq_true, assertionCheck_correct]
  exact ⟨fun h x => h x (packetList_complete _ _ x), fun h x _ => h x⟩

def equivalenceAll (p q : Policy (FieldDD.Pkt d n)) : Bool :=
  (packetList n d).all (equivalenceCheckAt p q)

theorem equivalenceAll_correct (p q : Policy (FieldDD.Pkt d n)) :
    equivalenceAll p q = true ↔ ∀ x, equivalentAt p q x := by
  simp only [equivalenceAll, List.all_eq_true, equivalenceCheckAt_correct]
  exact ⟨fun h x => h x (packetList_complete _ _ x), fun h x _ => h x⟩

end TemporalNetKAT
