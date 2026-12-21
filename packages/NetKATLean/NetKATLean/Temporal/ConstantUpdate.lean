import NetKATLean.Temporal.SparseUpdate

/-! Factor packet-independent updates through the monitor field. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {d n : Nat}

def lastDispatch (a : Formula (FieldDD.Pkt d n))
    (branch : Fin (width a) → SPPProgram (d+1) (n+width a)) :
    List (Fin (width a)) → SPPProgram (d+1) (n+width a)
  | [] => .drop
  | i :: rest => .union
      (.seq (.test (.pFieldEq ⟨Fin.last d, Fin.natAdd n i⟩)) (branch i))
      (lastDispatch a branch rest)

theorem lastTest_out (a : Formula (FieldDD.Pkt d n)) (i : Fin (width a))
    (h out : History (FieldDD.Pkt (d+1) (n+width a))) :
    (denote (schema := FieldDD.schema (d+1) (n+width a))
      (.test (.pFieldEq ⟨Fin.last d, Fin.natAdd n i⟩))).holds h out ↔
      h.head (Fin.last d) = Fin.natAdd n i ∧ out = h := by
  change (satHistory (schema := FieldDD.schema (d+1) (n+width a)) _ h ∧ h = out) ↔ _
  rw [satHistory_iff_eval]
  change (decide (h.head (Fin.last d) = Fin.natAdd n i) = true ∧ h = out) ↔ _
  simp [eq_comm]

theorem lastDispatch_out (a : Formula (FieldDD.Pkt d n))
    (branch : Fin (width a) → SPPProgram (d+1) (n+width a))
    (xs : List (Fin (width a))) (h out : History (FieldDD.Pkt (d+1) (n+width a))) :
    (denote (lastDispatch a branch xs)).holds h out ↔
      ∃ i ∈ xs, h.head (Fin.last d) = Fin.natAdd n i ∧
        (denote (branch i)).holds h out := by
  induction xs with
  | nil => change False ↔ _; simp
  | cons i xs ih =>
    change ((∃ m, (denote (schema := FieldDD.schema (d+1) (n+width a))
      (.test (.pFieldEq ⟨Fin.last d, Fin.natAdd n i⟩))).holds h m ∧
        (denote (branch i)).holds m out) ∨
      (denote (lastDispatch a branch xs)).holds h out) ↔ _
    rw [ih]
    constructor
    · rintro (⟨m, hm, hb⟩ | ⟨j, hj, he, hb⟩)
      · obtain ⟨he, rfl⟩ := (lastTest_out a i h m).mp hm
        exact ⟨i, List.mem_cons_self, he, hb⟩
      · exact ⟨j, List.mem_cons_of_mem _ hj, he, hb⟩
    · rintro ⟨j, hj, he, hb⟩
      rcases List.mem_cons.mp hj with rfl | hj
      · exact Or.inl ⟨h, (lastTest_out a j h h).mpr ⟨he, rfl⟩, hb⟩
      · exact Or.inr ⟨j, hj, he, hb⟩

def constantUpdate (a : Formula (FieldDD.Pkt d n)) (y : FieldDD.Pkt d n) :
    SPPProgram (d+1) (n+width a) :=
  .seq .dup (lastDispatch a (fun i =>
    let m := (memoryEquivFin a).symm i
    writeFields (schema := FieldDD.schema (d+1) (n+width a)) (List.finRange (d+1))
      (uniformPack a (y, tick a m y))) (List.finRange (width a)))

theorem constantUpdate_out (a : Formula (FieldDD.Pkt d n))
    (f : FieldDD.Pkt d n → FieldDD.Pkt d n) (y : FieldDD.Pkt d n)
    (constant : ∀ x, f x = y) (h : History (FieldDD.Pkt d n))
    (out : History (FieldDD.Pkt (d+1) (n+width a))) :
    (denote (constantUpdate a y)).holds
      (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h) out ↔
    out = encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a)
      (h.prepend (f h.head)) := by
  change (∃ m, m = (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a
      (uniformPack a) h).prepend (uniformPack a (h.head, historyMemory a h.toList)) ∧
    (denote (lastDispatch a (fun i =>
      writeFields (schema := FieldDD.schema (d+1) (n+width a)) (List.finRange (d+1))
        (uniformPack a (y, tick a ((memoryEquivFin a).symm i) y)))
      (List.finRange (width a)))).holds m out) ↔ _
  constructor
  · rintro ⟨m, rfl, hm⟩
    rw [lastDispatch_out] at hm
    obtain ⟨i, _, he, hb⟩ := hm
    change (uniformPack a (h.head, historyMemory a h.toList)) (Fin.last d) = _ at he
    simp only [uniformPack, Fin.snoc_last] at he
    have hi : (memoryEquivFin a).symm i = historyMemory a h.toList := by
      apply (memoryEquivFin a).injective
      simpa using ((Fin.natAdd_inj _).mp he).symm
    rw [writeAll_correct _ (fun i => List.mem_finRange i), hi] at hb
    rw [encodeHist_prepend]
    simpa [trackedUpdate, constant, History.prepend] using hb
  · intro ho
    refine ⟨_, rfl, ?_⟩
    rw [lastDispatch_out]
    refine ⟨memoryEquivFin a (historyMemory a h.toList), List.mem_finRange _, ?_, ?_⟩
    · change (uniformPack a (h.head, historyMemory a h.toList)) (Fin.last d) = _
      simp [uniformPack]
    · rw [writeAll_correct _ (fun i => List.mem_finRange i)]
      rw [ho, encodeHist_prepend]
      simp [trackedUpdate, constant, History.prepend]

/-- Return a constant output when the function is constant on the finite schema. -/
def constantCandidate (f : FieldDD.Pkt d n → FieldDD.Pkt d n) : Option (FieldDD.Pkt d n) :=
  match packetList n d with
  | [] => none
  | x :: xs => if xs.all (fun z => f z == f x) then some (f x) else none

theorem constantCandidate_sound (f : FieldDD.Pkt d n → FieldDD.Pkt d n)
    (y : FieldDD.Pkt d n) (hy : constantCandidate f = some y) : ∀ x, f x = y := by
  unfold constantCandidate at hy
  split at hy
  · contradiction
  · rename_i x xs he
    split at hy
    · rename_i hall
      have eq : f x = y := Option.some.inj hy
      intro z
      have hz := packetList_complete n d z
      rw [he] at hz
      rcases List.mem_cons.mp hz with rfl | hz
      · exact eq
      · have h := List.all_eq_true.mp hall z hz
        exact (beq_iff_eq.mp h).trans eq
    · contradiction

def factoredUpdate (a : Formula (FieldDD.Pkt d n))
    (f : FieldDD.Pkt d n → FieldDD.Pkt d n) : SPPProgram (d+1) (n+width a) :=
  match constantCandidate f with
  | some y => constantUpdate a y
  | none => sparseUpdate a f

theorem factoredUpdate_out (a : Formula (FieldDD.Pkt d n))
    (f : FieldDD.Pkt d n → FieldDD.Pkt d n)
    (h : History (FieldDD.Pkt d n)) (out : History (FieldDD.Pkt (d+1) (n+width a))) :
    (denote (factoredUpdate a f)).holds
      (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h) out ↔
    out = encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a)
      (h.prepend (f h.head)) := by
  unfold factoredUpdate
  split
  · rename_i y hy
    exact constantUpdate_out a f y (constantCandidate_sound f y hy) h out
  · exact sparseUpdate_out a f h out

variable {G : Type}

def factoredCode (a : Formula (FieldDD.Pkt d n)) (read : G → Memory a → Bool) :
    IndexedPolicy (FieldDD.Pkt d n) G → SPPProgram (d+1) (n+width a)
  | .guard g => .test (memoryPredicate a read g (List.finRange (width a)))
  | .update f => factoredUpdate a f
  | .union p q => .union (factoredCode a read p) (factoredCode a read q)
  | .seq p q => .seq (factoredCode a read p) (factoredCode a read q)
  | .star p => .star (factoredCode a read p)

theorem factoredCode_simulates
    (a : Formula (FieldDD.Pkt d n)) (meaning : G → Formula (FieldDD.Pkt d n))
    (read : G → Memory a → Bool)
    (reads : ∀ g h, read g (historyMemory a h) = true ↔ Sat (meaning g) h)
    (p : IndexedPolicy (FieldDD.Pkt d n) G) :
    Simulates (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a))
      (indexedRel meaning p) (denote (factoredCode a read p)).holds := by
  induction p with
  | guard g =>
    have spec : ∀ h out,
        (denote (schema := FieldDD.schema (d+1) (n+width a)) (factoredCode a read (.guard g))).holds
          (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h) out ↔
        Sat (meaning g) h.toList ∧ out = encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h := by
      intro h out
      rw [show (denote (schema := FieldDD.schema (d+1) (n+width a)) (factoredCode a read (.guard g))).holds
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
      exact (factoredUpdate_out a f h _).mpr
        (congrArg (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a)) he)
    · intro h out hr
      have he := (factoredUpdate_out a f h out).mp hr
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
