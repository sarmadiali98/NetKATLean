import NetKATLean.Temporal.Frontend
import NetKATLean.Temporal.TraceTransport

/-! Equivalence from a specified singleton history. -/
namespace TemporalNetKAT

open KATLean KATLean.Native
open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {schema : PacketSchema}

theorem restricted_holds (z : schema.Packet) (p : Program schema)
    (h k : History schema.Packet) :
    (denote (.seq (.completeTest z) p)).holds h k ↔
      h.head = z ∧ (denote p).holds h k := by
  change (∃ m, (holdsComplete z h.head ∧ h = m) ∧
    (denote p).holds m k) ↔ _
  simp [holdsComplete_iff_eq]

theorem restricted_check_correct {d n : Nat} (z : FieldDD.Pkt d n)
    (p q : SPPProgram d n) :
    regionCheck (.seq (.completeTest z) p) (.seq (.completeTest z) q) = true ↔
      ∀ k, (denote p).holds ⟨z, []⟩ k ↔ (denote q).holds ⟨z, []⟩ k := by
  rw [regionCheck_correct]
  constructor
  · intro eq k
    have hh := congrArg (fun r : KATLean.Rel (History (FieldDD.Pkt d n)) =>
      r.holds ⟨z, []⟩ k) eq
    have hh' : (denote (schema := FieldDD.schema d n) (.seq (.completeTest z) p)).holds ⟨z, []⟩ k ↔
        (denote (schema := FieldDD.schema d n) (.seq (.completeTest z) q)).holds ⟨z, []⟩ k := Iff.of_eq hh
    simpa only [restricted_holds, true_and] using hh'
  · intro same
    apply KATLean.Rel.ext_holds
    intro h k
    rw [restricted_holds, restricted_holds]
    constructor
    · rintro ⟨hh, hr⟩
      exact ⟨hh, (behavior_at_head p q z same h k hh).mp hr⟩
    · rintro ⟨hh, hr⟩
      exact ⟨hh, (behavior_at_head p q z same h k hh).mpr hr⟩

variable {α : Type}

def jointLeft (p q : Policy α) : IndexedPolicy α (Index (guards p ++ guards q)) :=
  mapGuards (leftIndex (guards p) (guards q)) (number p)

def jointRight (p q : Policy α) : IndexedPolicy α (Index (guards p ++ guards q)) :=
  mapGuards (rightIndex (guards p) (guards q)) (number q)

theorem jointLeft_correct (p q : Policy α) :
    indexedSource (indexed (guards p ++ guards q)) (jointLeft p q) = p := by
  rw [jointLeft, source_mapGuards]
  have eq : indexed (guards p ++ guards q) ∘ leftIndex (guards p) (guards q) =
      indexed (guards p) := funext (indexed_left _ _)
  rw [eq, number_correct]

theorem jointRight_correct (p q : Policy α) :
    indexedSource (indexed (guards p ++ guards q)) (jointRight p q) = q := by
  rw [jointRight, source_mapGuards]
  have eq : indexed (guards p ++ guards q) ∘ rightIndex (guards p) (guards q) =
      indexed (guards q) := funext (indexed_right _ _)
  rw [eq, number_correct]

theorem simulations_equivalent {X Y : Type} (enc : X → Y)
    (inj : Function.Injective enc) (r r' : X → X → Prop) (s s' : Y → Y → Prop)
    (hs : Simulates enc r s) (ht : Simulates enc r' s') (x : X) :
    (∀ k, s (enc x) k ↔ s' (enc x) k) ↔ (∀ k, r x k ↔ r' x k) := by
  constructor
  · intro eq k
    constructor
    · intro hr
      obtain ⟨j, hj, hj'⟩ := ht.2 _ _ ((eq _).mp (hs.1 _ _ hr))
      exact (inj hj) ▸ hj'
    · intro hr
      obtain ⟨j, hj, hj'⟩ := hs.2 _ _ ((eq _).mpr (ht.1 _ _ hr))
      exact (inj hj) ▸ hj'
  · intro eq k
    constructor
    · intro hr
      obtain ⟨j, rfl, hj⟩ := hs.2 _ _ hr
      exact ht.1 _ _ ((eq _).mp hj)
    · intro hr
      obtain ⟨j, rfl, hj⟩ := ht.2 _ _ hr
      exact hs.1 _ _ ((eq _).mpr hj)

def equivalentAt {d n : Nat} (p q : Policy (FieldDD.Pkt d n))
    (x : FieldDD.Pkt d n) : Prop :=
  ∀ k : History (FieldDD.Pkt d n), Rel p [x] k.toList ↔ Rel q [x] k.toList

def equivalenceCheckAt {d n : Nat} (p q : Policy (FieldDD.Pkt d n))
    (x : FieldDD.Pkt d n) : Bool :=
  let a := bundle (guards p ++ guards q)
  let read := readIndex (guards p ++ guards q)
  let z := uniformPack a (x, historyMemory a [x])
  regionCheck
    (.seq (.completeTest z) (uniformIndexedCode a read (jointLeft p q)))
    (.seq (.completeTest z) (uniformIndexedCode a read (jointRight p q)))

theorem equivalenceCheckAt_correct {d n : Nat} (p q : Policy (FieldDD.Pkt d n))
    (x : FieldDD.Pkt d n) :
    equivalenceCheckAt p q x = true ↔ equivalentAt p q x := by
  unfold equivalenceCheckAt equivalentAt
  rw [restricted_check_correct]
  let fs := guards p ++ guards q
  let a := bundle fs
  let read := readIndex fs
  let enc := uniformPack (d := d) (n := n) a
  let h : History (FieldDD.Pkt d n) := ⟨x, []⟩
  have head : (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a enc h) =
      ⟨enc (x, historyMemory a [x]), []⟩ := rfl
  have left := uniformIndexed_simulates a (indexed fs) read (readIndex_correct fs)
    (jointLeft p q)
  have right := uniformIndexed_simulates a (indexed fs) read (readIndex_correct fs)
    (jointRight p q)
  have eq := simulations_equivalent
    (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a enc)
    (encodeHist_injective (schema := FieldDD.schema (d+1) (n+width a)) a enc (uniformPack_injective a)) _ _ _ _ left right h
  rw [head] at eq
  change (∀ k, (denote (uniformIndexedCode a read (jointLeft p q))).holds
      ⟨enc (x, historyMemory a [x]), []⟩ k ↔
      (denote (uniformIndexedCode a read (jointRight p q))).holds
        ⟨enc (x, historyMemory a [x]), []⟩ k) ↔ _
  rw [eq]
  simp only [indexedRel, fs, jointLeft_correct, jointRight_correct]
  rfl

end TemporalNetKAT
