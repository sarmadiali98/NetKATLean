import NetKATLean.Temporal.ConstantUpdate
import NetKATLean.Temporal.Safety

/-! Uniform symbolic checking for policies with multiple temporal guards. -/
namespace TemporalNetKAT

open KATLean KATLean.Native
open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {d n : Nat} {G : Type}

def uniformIndexedCode (a : Formula (FieldDD.Pkt d n))
    (read : G → Memory a → Bool) (p : IndexedPolicy (FieldDD.Pkt d n) G) :
    SPPProgram (d+1) (n+width a) :=
  factoredCode a read p

theorem uniformIndexed_simulates (a : Formula (FieldDD.Pkt d n))
    (meaning : G → Formula (FieldDD.Pkt d n)) (read : G → Memory a → Bool)
    (reads : ∀ g h, read g (historyMemory a h) = true ↔ Sat (meaning g) h)
    (p : IndexedPolicy (FieldDD.Pkt d n) G) :
    Simulates (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a))
      (indexedRel meaning p) (denote (uniformIndexedCode a read p)).holds :=
  factoredCode_simulates a meaning read reads p

def indexedSafeAt (meaning : G → Formula (FieldDD.Pkt d n))
    (p : IndexedPolicy (FieldDD.Pkt d n) G) (x : FieldDD.Pkt d n) : Prop :=
  ∀ k, ¬ indexedRel meaning p ⟨x, []⟩ k

def checkIndexedAt (a : Formula (FieldDD.Pkt d n)) (read : G → Memory a → Bool)
    (p : IndexedPolicy (FieldDD.Pkt d n) G) (x : FieldDD.Pkt d n) : Bool :=
  regionCheck
    (.seq (.completeTest (uniformPack a (x, historyMemory a [x])))
      (uniformIndexedCode a read p)) .drop

theorem checkIndexedAt_correct (a : Formula (FieldDD.Pkt d n))
    (meaning : G → Formula (FieldDD.Pkt d n)) (read : G → Memory a → Bool)
    (reads : ∀ g h, read g (historyMemory a h) = true ↔ Sat (meaning g) h)
    (p : IndexedPolicy (FieldDD.Pkt d n) G) (x : FieldDD.Pkt d n) :
    checkIndexedAt a read p x = true ↔ indexedSafeAt meaning p x := by
  unfold checkIndexedAt indexedSafeAt
  rw [regionCheck_correct]
  let initialH : History (FieldDD.Pkt d n) := ⟨x, []⟩
  let targetH := encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) initialH
  have headEq : targetH.head = uniformPack a (x, historyMemory a [x]) := rfl
  have sim := uniformIndexed_simulates a meaning read reads p
  constructor
  · intro he k hk
    have ht := sim.1 _ _ hk
    have eq : (denote (schema := FieldDD.schema (d+1) (n+width a))
        (.seq (.completeTest (uniformPack a (x, historyMemory a [x])))
          (uniformIndexedCode a read p))) =
        denote (.drop : SPPProgram (d+1) (n+width a)) := he
    have run : (denote (schema := FieldDD.schema (d+1) (n+width a))
        (.seq (.completeTest (uniformPack a (x, historyMemory a [x])))
          (uniformIndexedCode a read p))).holds targetH
            (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) k) :=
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
      have reachable : ∃ out, (denote (uniformIndexedCode a read p)).holds targetH out :=
        (output_from_same_head _ h targetH (hh'.trans headEq.symm)).mp ⟨k, hr⟩
      obtain ⟨out, ho⟩ := reachable
      obtain ⟨j, _, hj⟩ := sim.2 _ _ ho
      exact (hs j hj).elim
    · intro hf
      exact hf.elim

def bundledCheckAt (fs : List (Formula (FieldDD.Pkt d n)))
    (p : IndexedPolicy (FieldDD.Pkt d n) (Index fs)) (x : FieldDD.Pkt d n) : Bool :=
  checkIndexedAt (bundle fs) (readIndex fs) p x

theorem bundledCheckAt_correct (fs : List (Formula (FieldDD.Pkt d n)))
    (p : IndexedPolicy (FieldDD.Pkt d n) (Index fs)) (x : FieldDD.Pkt d n) :
    bundledCheckAt fs p x = true ↔ indexedSafeAt (indexed fs) p x :=
  checkIndexedAt_correct (bundle fs) (indexed fs) (readIndex fs)
    (readIndex_correct fs) p x

end TemporalNetKAT
