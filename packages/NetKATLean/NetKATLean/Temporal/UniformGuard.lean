import NetKATLean.Temporal.Indexed
import NetKATLean.Temporal.Uniform

/-! Compile temporal tests using only the field holding the monitor state. -/
namespace TemporalNetKAT

open KATLean KATLean.Native
open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {d n : Nat} {G : Type}

def memoryPredicate (a : Formula (FieldDD.Pkt d n)) (read : G → Memory a → Bool)
    (g : G) : List (Fin (width a)) → Predicate (FieldDD.schema (d+1) (n+width a))
  | [] => .pFalse
  | i :: rest =>
    let tail := memoryPredicate a read g rest
    if read g ((memoryEquivFin a).symm i) then
      .pOr (.pFieldEq ⟨Fin.last d, Fin.natAdd n i⟩) tail
    else tail

theorem memoryPredicate_eval (a : Formula (FieldDD.Pkt d n))
    (read : G → Memory a → Bool) (g : G) (xs : List (Fin (width a)))
    (p : FieldDD.Pkt (d+1) (n+width a)) :
    (memoryPredicate a read g xs).eval p = true ↔
      ∃ i ∈ xs, read g ((memoryEquivFin a).symm i) = true ∧
        p (Fin.last d) = Fin.natAdd n i := by
  induction xs with
  | nil => simp [memoryPredicate, Predicate.eval]
  | cons i xs ih =>
    by_cases h : read g ((memoryEquivFin a).symm i) = true
    · simp [memoryPredicate, h, Predicate.eval, Bool.or_eq_true, ih]
    · simp [memoryPredicate, h, ih]

theorem uniformGuard_out (a : Formula (FieldDD.Pkt d n))
    (read : G → Memory a → Bool) (g : G) (h out : History (FieldDD.Pkt (d+1) (n+width a)))
    (m : Memory a) (x : FieldDD.Pkt d n)
    (head : h.head = uniformPack a (x, m)) :
    (denote (.test (memoryPredicate a read g (List.finRange (width a))))).holds h out ↔
      read g m = true ∧ out = h := by
  change (satHistory (schema := FieldDD.schema (d+1) (n+width a)) _ h ∧ h = out) ↔ _
  rw [satHistory_iff_eval]
  change ((memoryPredicate a read g _).eval h.head = true ∧ h = out) ↔ _
  rw [memoryPredicate_eval]
  constructor
  · rintro ⟨⟨i, _, hi, he⟩, ho⟩
    rw [head] at he
    simp only [uniformPack, Fin.snoc_last] at he
    have eq := (Fin.natAdd_inj _).mp he
    have hm : m = (memoryEquivFin a).symm i := (memoryEquivFin a).injective (by simpa using eq)
    exact ⟨hm ▸ hi, ho.symm⟩
  · rintro ⟨hr, rfl⟩
    refine ⟨⟨memoryEquivFin a m, List.mem_finRange _, by simpa using hr, ?_⟩, rfl⟩
    simp [head, uniformPack]

def uniformGuardCode (a : Formula (FieldDD.Pkt d n)) (read : G → Memory a → Bool) :
    IndexedPolicy (FieldDD.Pkt d n) G → SPPProgram (d+1) (n+width a)
  | .guard g => .test (memoryPredicate a read g (List.finRange (width a)))
  | .update f => updateCode a (uniformPack a) (uniformKeys a) (List.finRange (d+1)) f
  | .union p q => .union (uniformGuardCode a read p) (uniformGuardCode a read q)
  | .seq p q => .seq (uniformGuardCode a read p) (uniformGuardCode a read q)
  | .star p => .star (uniformGuardCode a read p)

theorem uniformGuardCode_simulates
    (a : Formula (FieldDD.Pkt d n)) (meaning : G → Formula (FieldDD.Pkt d n))
    (read : G → Memory a → Bool)
    (reads : ∀ g h, read g (historyMemory a h) = true ↔ Sat (meaning g) h)
    (p : IndexedPolicy (FieldDD.Pkt d n) G) :
    Simulates (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a))
      (indexedRel meaning p) (denote (uniformGuardCode a read p)).holds := by
  induction p with
  | guard g =>
    have spec : ∀ h out,
        (denote (schema := FieldDD.schema (d+1) (n+width a)) (uniformGuardCode a read (.guard g))).holds
          (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h) out ↔
        Sat (meaning g) h.toList ∧ out = encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) h := by
      intro h out
      rw [show (denote (schema := FieldDD.schema (d+1) (n+width a)) (uniformGuardCode a read (.guard g))).holds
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
      exact (updateCode_out (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) (uniformKeys a) (List.finRange (d+1)) (uniformKeys_complete a) (fun f => List.mem_finRange f) (uniformPack_injective a) f h _).mpr
        (congrArg (encodeHist (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a)) he)
    · intro h out hr
      have he := (updateCode_out (schema := FieldDD.schema (d+1) (n+width a)) a (uniformPack a) (uniformKeys a) (List.finRange (d+1)) (uniformKeys_complete a) (fun f => List.mem_finRange f) (uniformPack_injective a) f h out).mp hr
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
