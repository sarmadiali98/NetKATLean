import NetKATLean.Temporal.UniformGuard

/-! Omit assignments to unchanged fields in compiled temporal updates. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {d n : Nat}

/-- Fields whose values differ between the source and destination packets. -/
def changedFields (src dst : FieldDD.Pkt d n) : List (Fin d) :=
  (List.finRange d).filter fun i => src i != dst i

theorem sparseWrite_correct (src dst : FieldDD.Pkt d n)
    (h out : History (FieldDD.Pkt d n)) (head : h.head = src) :
    (denote (schema := FieldDD.schema d n)
      (writeFields (schema := FieldDD.schema d n) (changedFields src dst) dst)).holds h out ↔
      out = ⟨dst, h.tail⟩ := by
  rw [writeFields_correct]
  have eq : writes (schema := FieldDD.schema d n) (changedFields src dst) dst h.head = dst := by
    funext i
    by_cases diff : src i = dst i
    · have absent : i ∉ changedFields src dst := by
        simp [changedFields, diff]
      rw [writes_away _ _ _ _ absent, head, diff]
    · have present : i ∈ changedFields src dst := by
        simp only [changedFields, List.mem_filter, List.mem_finRange, true_and, bne_iff_ne]
        exact ⟨List.mem_finRange _, diff⟩
      exact writes_at _ _ _ _ present
  rw [eq]

def sparseUpdate (a : Formula (FieldDD.Pkt d n)) (f : FieldDD.Pkt d n → FieldDD.Pkt d n) :
    SPPProgram (d+1) (n+width a) :=
  .seq .dup (dispatchBy (uniformKeys a) (uniformPack a) fun p =>
    let src := uniformPack a p
    let dst := uniformPack a (trackedUpdate a f p)
    writeFields (schema := FieldDD.schema (d+1) (n+width a)) (changedFields src dst) dst)

theorem sparseUpdate_out (a : Formula (FieldDD.Pkt d n))
    (f : FieldDD.Pkt d n → FieldDD.Pkt d n)
    (h : History (FieldDD.Pkt d n)) (out : History (FieldDD.Pkt (d+1) (n+width a))) :
    (denote (sparseUpdate a f)).holds
      (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h) out ↔
    out = encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a)
      (h.prepend (f h.head)) := by
  change (∃ m : History (FieldDD.Pkt (d+1) (n+width a)),
    m = (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h).prepend
      (uniformPack a (h.head, historyMemory a h.toList)) ∧
    (denote (schema := FieldDD.schema (d+1) (n+width a))
      (dispatchBy (uniformKeys a) (uniformPack a) (fun p =>
        writeFields (schema := FieldDD.schema (d+1) (n+width a))
          (changedFields (uniformPack a p) (uniformPack a (trackedUpdate a f p)))
          (uniformPack a (trackedUpdate a f p))))).holds m out) ↔ _
  constructor
  · rintro ⟨m, rfl, hm⟩
    rw [dispatchBy_correct] at hm
    obtain ⟨p, _, he, hp⟩ := hm
    change uniformPack a (h.head, historyMemory a h.toList) = uniformPack a p at he
    have eq := uniformPack_injective a he
    subst p
    rw [sparseWrite_correct (uniformPack a (h.head, historyMemory a h.toList))
      (uniformPack a (trackedUpdate a f (h.head, historyMemory a h.toList))) _ _ rfl] at hp
    rw [encodeHist_prepend]
    exact hp
  · intro ho
    refine ⟨_, rfl, ?_⟩
    rw [dispatchBy_correct]
    refine ⟨(h.head, historyMemory a h.toList), uniformKeys_complete a _, rfl, ?_⟩
    rw [sparseWrite_correct (uniformPack a (h.head, historyMemory a h.toList))
      (uniformPack a (trackedUpdate a f (h.head, historyMemory a h.toList))) _ _ rfl, ho, encodeHist_prepend]
    rfl

def sparseCode (a : Formula (FieldDD.Pkt d n)) (read : G → Memory a → Bool) :
    IndexedPolicy (FieldDD.Pkt d n) G → SPPProgram (d+1) (n+width a)
  | .guard g => .test (memoryPredicate a read g (List.finRange (width a)))
  | .update f => sparseUpdate a f
  | .union p q => .union (sparseCode a read p) (sparseCode a read q)
  | .seq p q => .seq (sparseCode a read p) (sparseCode a read q)
  | .star p => .star (sparseCode a read p)

theorem sparseCode_simulates
    (a : Formula (FieldDD.Pkt d n)) (meaning : G → Formula (FieldDD.Pkt d n))
    (read : G → Memory a → Bool)
    (reads : ∀ g h, read g (historyMemory a h) = true ↔ Sat (meaning g) h)
    (p : IndexedPolicy (FieldDD.Pkt d n) G) :
    Simulates (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a))
      (indexedRel meaning p) (denote (sparseCode a read p)).holds := by
  induction p with
  | guard g =>
    have spec : ∀ h out,
        (denote (schema := FieldDD.schema (d+1) (n+width a)) (sparseCode a read (.guard g))).holds
          (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h) out ↔
        Sat (meaning g) h.toList ∧ out = encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h := by
      intro h out
      rw [show (denote (schema := FieldDD.schema (d+1) (n+width a)) (sparseCode a read (.guard g))).holds
          (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h) out ↔
          read g (historyMemory a h.toList) = true ∧ out = encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h from
        uniformGuard_out a read g _ _ _ h.head rfl]
      rw [reads]
    constructor
    · intro h k hr
      obtain ⟨ha, he⟩ := hr
      have eq := history_ext he
      subst k
      exact (spec _ _).mpr ⟨ha, rfl⟩
    · intro h out hr
      obtain ⟨ha, he⟩ := (spec _ _).mp hr
      exact ⟨h, he, ha, rfl⟩
  | update f =>
    constructor
    · intro h k hr
      have he : k = h.prepend (f h.head) := by
        obtain ⟨x, xs, hh, hk⟩ := hr
        apply history_ext
        change k.toList = f h.head :: h.toList
        have hx := (List.cons.inj (show h.head :: h.tail = x :: xs from hh)).1
        rw [← hx] at hk
        exact hk
      exact (sparseUpdate_out a f h _).mpr
        (congrArg (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a)) he)
    · intro h out hr
      have he := (sparseUpdate_out a f h out).mp hr
      refine ⟨h.prepend (f h.head), he, ?_⟩
      exact ⟨h.head, h.tail, rfl, rfl⟩
  | union p q ip iq =>
    constructor
    · intro h k hr
      exact hr.elim (fun hp => Or.inl (ip.1 _ _ hp)) (fun hq => Or.inr (iq.1 _ _ hq))
    · intro h out hr
      cases hr with
      | inl hp =>
        obtain ⟨k, hk, he⟩ := ip.2 _ _ hp
        exact ⟨k, hk, Or.inl he⟩
      | inr hq =>
        obtain ⟨k, hk, he⟩ := iq.2 _ _ hq
        exact ⟨k, hk, Or.inr he⟩
  | seq p q ip iq =>
    constructor
    · intro h k hr
      obtain ⟨m, hp, hq⟩ := (indexed_seq meaning p q h k).mp hr
      exact ⟨_, ip.1 _ _ hp, iq.1 _ _ hq⟩
    · intro h out hr
      obtain ⟨m, hp, hq⟩ := hr
      obtain ⟨k, hk, he⟩ := ip.2 _ _ hp
      subst m
      obtain ⟨l, hl, hf⟩ := iq.2 _ _ hq
      exact ⟨l, hl, (indexed_seq meaning p q h l).mpr ⟨k, he, hf⟩⟩
  | star p ip =>
    have paths := rtc_simulates (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a)) _ _ ip
    constructor
    · intro h k hr
      exact paths.1 _ _ ((indexed_star meaning p h k).mp hr)
    · intro h out hr
      obtain ⟨k, hk, hp⟩ := paths.2 _ _ hr
      exact ⟨k, hk, (indexed_star meaning p h k).mpr hp⟩

end TemporalNetKAT
