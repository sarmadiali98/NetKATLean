import NetKATLean.Temporal.Bundle
import NetKATLean.Temporal.CompilerSimulation

/-! Compile policies with several temporal guards sharing finite memory. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {α G : Type} {schema : PacketSchema}

inductive IndexedPolicy (α G : Type) where
  | guard (g : G)
  | update (f : α → α)
  | union (p q : IndexedPolicy α G)
  | seq (p q : IndexedPolicy α G)
  | star (p : IndexedPolicy α G)

def indexedSource (meaning : G → Formula α) : IndexedPolicy α G → Policy α
  | .guard g => .test (meaning g)
  | .update f => .update f
  | .union p q => .union (indexedSource meaning p) (indexedSource meaning q)
  | .seq p q => .seq (indexedSource meaning p) (indexedSource meaning q)
  | .star p => .star (indexedSource meaning p)

def indexedRel (meaning : G → Formula α) (p : IndexedPolicy α G)
    (h k : History α) : Prop := Rel (indexedSource meaning p) h.toList k.toList

def indexedCode (a : Formula α) (enc : α × Memory a → schema.Packet)
    (read : G → Memory a → Bool) (keys : List (α × Memory a))
    (fields : List schema.Field) : IndexedPolicy α G → Program schema
  | .guard g => dispatchBy keys enc (fun p => if read g p.2 then .id else .drop)
  | .update f => updateCode a enc keys fields f
  | .union p q => .union (indexedCode a enc read keys fields p)
      (indexedCode a enc read keys fields q)
  | .seq p q => .seq (indexedCode a enc read keys fields p)
      (indexedCode a enc read keys fields q)
  | .star p => .star (indexedCode a enc read keys fields p)

variable (meaning : G → Formula α) (a : Formula α)
variable (enc : α × Memory a → schema.Packet) (read : G → Memory a → Bool)

theorem indexed_guard_out (reads : ∀ g h,
    read g (historyMemory a h) = true ↔ Sat (meaning g) h)
    (keys : List (α × Memory a)) (complete : ∀ p, p ∈ keys)
    (inject : Function.Injective enc) (g : G) (h : History α)
    (out : History schema.Packet) :
    (denote (dispatchBy keys enc (fun p => if read g p.2 then .id else .drop))).holds
      (encodeHist a enc h) out ↔ Sat (meaning g) h.toList ∧ out = encodeHist a enc h := by
  rw [dispatchBy_correct]
  constructor
  · rintro ⟨p, _, he, hb⟩
    rw [encodeHist_head] at he
    have eq := inject he
    subst p
    by_cases ht : read g (historyMemory a h.toList) = true
    · simp [ht, denote] at hb
      exact ⟨(reads _ _).mp ht, hb.symm⟩
    · simp [ht, denote] at hb
  · rintro ⟨ha, he⟩
    subst out
    have ht := (reads g h.toList).mpr ha
    exact ⟨_, complete _, rfl, by simp [ht, denote]⟩

theorem indexed_seq (p q : IndexedPolicy α G) (h k : History α) :
    indexedRel meaning (.seq p q) h k ↔
      ∃ m, indexedRel meaning p h m ∧ indexedRel meaning q m k := by
  constructor
  · rintro ⟨m, hp, hq⟩
    have hn := rel_nonempty (indexedSource meaning p) _ _ hp
    cases m with
    | nil => exact (hn rfl).elim
    | cons x xs => exact ⟨⟨x, xs⟩, hp, hq⟩
  · rintro ⟨m, hp, hq⟩
    exact ⟨_, hp, hq⟩

theorem indexed_star (p : IndexedPolicy α G) (h k : History α) :
    indexedRel meaning (.star p) h k ↔
      Relation.ReflTransGen (indexedRel meaning p) h k := by
  change (h.toList ≠ [] ∧ Relation.ReflTransGen (Rel (indexedSource meaning p))
    h.toList k.toList) ↔ _
  rw [← rtc_lift (Rel (indexedSource meaning p)) (rel_nonempty _) h k]
  exact ⟨And.right, fun hp => ⟨h.toList_ne_nil, hp⟩⟩

theorem indexedCode_simulates
    (reads : ∀ g h, read g (historyMemory a h) = true ↔ Sat (meaning g) h)
    (keys : List (α × Memory a)) (fields : List schema.Field)
    (complete : ∀ p, p ∈ keys) (allFields : ∀ f, f ∈ fields)
    (inject : Function.Injective enc) (p : IndexedPolicy α G) :
    Simulates (encodeHist a enc) (indexedRel meaning p)
      (denote (indexedCode a enc read keys fields p)).holds := by
  induction p with
  | guard g =>
    have spec : ∀ h out,
        (denote (indexedCode a enc read keys fields (.guard g))).holds
          (encodeHist a enc h) out ↔
        Sat (meaning g) h.toList ∧ out = encodeHist a enc h :=
      indexed_guard_out meaning a enc read reads keys complete inject g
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
      exact (updateCode_out a enc keys fields complete allFields inject f h _).mpr
        (congrArg (encodeHist a enc) he)
    · intro h out hr
      have he := (updateCode_out a enc keys fields complete allFields inject f h out).mp hr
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
    have paths := rtc_simulates (encodeHist a enc) _ _ ip
    constructor
    · intro h k hr
      exact paths.1 _ _ ((indexed_star meaning p h k).mp hr)
    · intro h out hr
      obtain ⟨k, hk, hp⟩ := paths.2 _ _ hr
      exact ⟨k, hk, (indexed_star meaning p h k).mpr hp⟩

end TemporalNetKAT
