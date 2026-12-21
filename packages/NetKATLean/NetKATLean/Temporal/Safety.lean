import NetKATLean.Temporal.Uniform

/-! Verified safety checks from a singleton source history. -/
namespace TemporalNetKAT

open KATLean KATLean.Native
open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {schema : PacketSchema}

/-- Full NetKAT programs cannot inspect the incoming history tail. -/
theorem output_from_same_head (p : Program schema) (h h' : History schema.Packet)
    (same : h.head = h'.head) :
    (∃ k, (denote p).holds h k) ↔ ∃ k, (denote p).holds h' k := by
  have transfer : ∀ (u v : History schema.Packet), u.head = v.head →
      (∃ k, (denote p).holds u k) → ∃ k, (denote p).holds v k := by
    intro u v eq hr
    obtain ⟨k, hk⟩ := hr
    obtain ⟨snap, he, _⟩ := (denote_iff_emits p u k).mp hk
    rw [eq] at he
    exact ⟨_, he.sound v.tail⟩
  exact ⟨transfer _ _ same, transfer _ _ same.symm⟩

variable {d n : Nat}

/-- No execution of the source policy from this initial packet. -/
def safeAt (a : Formula (FieldDD.Pkt d n))
    (p : GuardedPolicy (FieldDD.Pkt d n)) (x : FieldDD.Pkt d n) : Prop :=
  ∀ k, ¬ sourceRel a p ⟨x, []⟩ k

/-- Restrict the input to the correctly initialized monitor state. -/
def checkAt (a : Formula (FieldDD.Pkt d n))
    (p : GuardedPolicy (FieldDD.Pkt d n)) (x : FieldDD.Pkt d n) : Bool :=
  regionCheck
    (.seq (.completeTest (uniformPack a (x, historyMemory a [x]))) (uniformCode a p))
    .drop

theorem checkAt_correct (a : Formula (FieldDD.Pkt d n))
    (p : GuardedPolicy (FieldDD.Pkt d n)) (x : FieldDD.Pkt d n) :
    checkAt a p x = true ↔ safeAt a p x := by
  unfold checkAt safeAt
  rw [regionCheck_correct]
  let initialH : History (FieldDD.Pkt d n) := ⟨x, []⟩
  let targetH := encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a
    (uniformPack a : FieldDD.Pkt d n × Memory a → (FieldDD.schema (d+1) (n+width a)).Packet)
    initialH
  have headEq : targetH.head = uniformPack a (x, historyMemory a [x]) := rfl
  have sim := uniformCode_simulates a p
  constructor
  · intro he k hk
    have ht := sim.1 _ _ hk
    have eq : (denote (schema := FieldDD.schema (d+1) (n+width a)) (.seq
        (.completeTest (uniformPack a (x, historyMemory a [x]))) (uniformCode a p))) =
        denote (.drop : SPPProgram (d+1) (n + width a)) := he
    have run : (denote (schema := FieldDD.schema (d+1) (n+width a)) (.seq
        (.completeTest (uniformPack a (x, historyMemory a [x]))) (uniformCode a p))).holds
          targetH (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) k) :=
      ⟨targetH, ⟨(holdsComplete_iff_eq _ _).mpr headEq, rfl⟩, ht⟩
    rw [eq] at run
    exact run
  · intro hs
    apply KATLean.Rel.ext_holds
    intro h k
    constructor
    · rintro ⟨m, ⟨hh, hm⟩, hr⟩
      have hh' := (holdsComplete_iff_eq _ _).mp hh
      subst m
      have reachable : ∃ out, (denote (uniformCode a p)).holds targetH out :=
        (output_from_same_head _ h targetH (hh'.trans headEq.symm)).mp ⟨k, hr⟩
      obtain ⟨out, ho⟩ := reachable
      obtain ⟨j, _, hj⟩ := sim.2 _ _ ho
      exact (hs j hj).elim
    · intro hf
      exact hf.elim

end TemporalNetKAT
