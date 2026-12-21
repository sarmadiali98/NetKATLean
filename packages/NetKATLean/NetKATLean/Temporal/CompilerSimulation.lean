import NetKATLean.Temporal.Simulation
import NetKATLean.Temporal.DispatchBy

/-! Compile a fixed temporal guard using any injective packet encoding.
The target schema can be uniform for use with the symbolic checker. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {α : Type} {schema : PacketSchema} (a : Formula α)
variable (enc : α × Memory a → schema.Packet)

def encodeHist (h : History α) : History schema.Packet :=
  ⟨enc (h.head, historyMemory a h.toList), (annotate a h.tail).map enc⟩

theorem encodeHist_head (h : History α) :
    (encodeHist a enc h).head = enc (h.head, historyMemory a h.toList) := rfl

theorem encodeHist_injective (inject : Function.Injective enc) :
    Function.Injective (encodeHist a enc) := by
  intro h k eq
  apply history_ext
  have he := congrArg History.toList eq
  change (annotate a h.toList).map enc = (annotate a k.toList).map enc at he
  have ha := inject.list_map he
  simpa [annotate_project] using congrArg (List.map Prod.fst) ha

theorem encodeHist_prepend (f : α → α) (h : History α) :
    encodeHist a enc (h.prepend (f h.head)) =
      (encodeHist a enc h).prepend
        (enc (trackedUpdate a f (h.head, historyMemory a h.toList))) := by
  cases h with
  | mk x xs =>
    change (⟨enc (f x, historyMemory a (f x :: x :: xs)),
      (annotate a (x :: xs)).map enc⟩ : History _) =
      ⟨enc (trackedUpdate a f (x, historyMemory a (x :: xs))),
        enc (x, historyMemory a (x :: xs)) :: (annotate a xs).map enc⟩
    rw [historyMemory_cons]
    rfl

def guardCode (keys : List (α × Memory a)) : Program schema :=
  dispatchBy keys enc (fun p => if value a p.2 then .id else .drop)

def updateCode (keys : List (α × Memory a)) (fields : List schema.Field)
    (f : α → α) : Program schema :=
  .seq .dup (dispatchBy keys enc (fun p =>
    writeFields fields (enc (trackedUpdate a f p))))

def code (keys : List (α × Memory a)) (fields : List schema.Field) :
    GuardedPolicy α → Program schema
  | .guard => guardCode a enc keys
  | .update f => updateCode a enc keys fields f
  | .union p q => .union (code keys fields p) (code keys fields q)
  | .seq p q => .seq (code keys fields p) (code keys fields q)
  | .star p => .star (code keys fields p)

def sourceRel (p : GuardedPolicy α) (h k : History α) : Prop :=
  Rel (source a p) h.toList k.toList

theorem source_update (f : α → α) (h k : History α) :
    sourceRel a (.update f) h k ↔ k = h.prepend (f h.head) := by
  cases h with
  | mk x xs =>
    cases k with
    | mk y ys =>
      simp [sourceRel, source, Rel, History.toList, History.prepend]

theorem source_guard (h k : History α) :
    sourceRel a .guard h k ↔ Sat a h.toList ∧ k = h := by
  constructor
  · rintro ⟨ha, eq⟩
    exact ⟨ha, history_ext eq⟩
  · rintro ⟨ha, he⟩
    subst k
    exact ⟨ha, rfl⟩

variable {a enc}

theorem guardCode_correct (keys : List (α × Memory a))
    (complete : ∀ p, p ∈ keys) (inject : Function.Injective enc)
    (h k : History α) :
    (denote (guardCode a enc keys)).holds (encodeHist a enc h) (encodeHist a enc k) ↔
      sourceRel a .guard h k := by
  rw [guardCode, dispatchBy_correct, source_guard]
  constructor
  · rintro ⟨p, _, he, hb⟩
    rw [encodeHist_head] at he
    have eq := inject he
    subst p
    by_cases ht : value a (historyMemory a h.toList) = true
    · simp [ht, denote] at hb
      have hk : k = h := encodeHist_injective a enc inject hb.symm
      exact ⟨(historyMemory_correct _ _).mp ht, hk⟩
    · simp [ht, denote] at hb
  · rintro ⟨ha, he⟩
    subst k
    refine ⟨(h.head, historyMemory a h.toList), complete _, rfl, ?_⟩
    have ht := (historyMemory_correct a h.toList).mpr ha
    simp [ht, denote]

variable {α : Type} {schema : PacketSchema}
variable (a : Formula α) (enc : α × Memory a → schema.Packet)

theorem guardCode_out (keys : List (α × Memory a))
    (complete : ∀ p, p ∈ keys) (inject : Function.Injective enc)
    (h : History α) (out : History schema.Packet) :
    (denote (guardCode a enc keys)).holds (encodeHist a enc h) out ↔
      Sat a h.toList ∧ out = encodeHist a enc h := by
  rw [guardCode, dispatchBy_correct]
  constructor
  · rintro ⟨p, _, he, hb⟩
    rw [encodeHist_head] at he
    have eq := inject he
    subst p
    by_cases ht : value a (historyMemory a h.toList) = true
    · simp [ht, denote] at hb
      exact ⟨(historyMemory_correct _ _).mp ht, hb.symm⟩
    · simp [ht, denote] at hb
  · rintro ⟨ha, he⟩
    subst out
    have ht := (historyMemory_correct a h.toList).mpr ha
    exact ⟨_, complete _, rfl, by simp [ht, denote]⟩

theorem updateCode_out (keys : List (α × Memory a))
    (fields : List schema.Field) (complete : ∀ p, p ∈ keys)
    (allFields : ∀ f, f ∈ fields) (inject : Function.Injective enc)
    (f : α → α) (h : History α) (out : History schema.Packet) :
    (denote (updateCode a enc keys fields f)).holds (encodeHist a enc h) out ↔
      out = encodeHist a enc (h.prepend (f h.head)) := by
  change (∃ m : History schema.Packet, m = (encodeHist a enc h).prepend
      (encodeHist a enc h).head ∧
      (denote (dispatchBy keys enc (fun p =>
        writeFields fields (enc (trackedUpdate a f p))))).holds m out) ↔ _
  constructor
  · rintro ⟨m, rfl, hm⟩
    rw [dispatchBy_correct] at hm
    obtain ⟨p, _, he, hp⟩ := hm
    change (encodeHist a enc h).head = enc p at he
    rw [encodeHist_head] at he
    have eq := inject he
    subst p
    rw [writeAll_correct fields allFields] at hp
    rw [encodeHist_prepend]
    exact hp
  · intro ho
    refine ⟨_, rfl, ?_⟩
    rw [dispatchBy_correct]
    refine ⟨(h.head, historyMemory a h.toList), complete _, rfl, ?_⟩
    rw [writeAll_correct fields allFields, ho, encodeHist_prepend]
    rfl

private theorem source_seq (p q : GuardedPolicy α) (h k : History α) :
    sourceRel a (.seq p q) h k ↔
      ∃ m, sourceRel a p h m ∧ sourceRel a q m k := by
  constructor
  · rintro ⟨m, hp, hq⟩
    have hn := rel_nonempty (source a p) _ _ hp
    cases m with
    | nil => exact (hn rfl).elim
    | cons x xs => exact ⟨⟨x, xs⟩, hp, hq⟩
  · rintro ⟨m, hp, hq⟩
    exact ⟨_, hp, hq⟩

private theorem source_star (p : GuardedPolicy α) (h k : History α) :
    sourceRel a (.star p) h k ↔
      Relation.ReflTransGen (sourceRel a p) h k := by
  change (h.toList ≠ [] ∧ Relation.ReflTransGen (Rel (source a p))
    h.toList k.toList) ↔ _
  rw [← rtc_lift (Rel (source a p)) (rel_nonempty _) h k]
  exact ⟨And.right, fun hp => ⟨h.toList_ne_nil, hp⟩⟩

/-- On coherent input histories the generated program has precisely the
encoded source outputs, even when the target output is initially arbitrary. -/
theorem code_simulates (keys : List (α × Memory a)) (fields : List schema.Field)
    (complete : ∀ p, p ∈ keys) (allFields : ∀ f, f ∈ fields)
    (inject : Function.Injective enc) (p : GuardedPolicy α) :
    Simulates (encodeHist a enc) (sourceRel a p)
      (denote (code a enc keys fields p)).holds := by
  induction p with
  | guard =>
    constructor
    · intro h k hr
      obtain ⟨ha, he⟩ := (source_guard a h k).mp hr
      subst k
      exact (guardCode_out a enc keys complete inject h _).mpr ⟨ha, rfl⟩
    · intro h out hr
      obtain ⟨ha, he⟩ := (guardCode_out a enc keys complete inject h out).mp hr
      exact ⟨h, he, (source_guard a h h).mpr ⟨ha, rfl⟩⟩
  | update f =>
    constructor
    · intro h k hr
      have he := (source_update a f h k).mp hr
      exact (updateCode_out a enc keys fields complete allFields inject f h _).mpr
        (congrArg (encodeHist a enc) he)
    · intro h out hr
      have he := (updateCode_out a enc keys fields complete allFields inject f h out).mp hr
      exact ⟨_, he, (source_update a f h _).mpr rfl⟩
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
      obtain ⟨m, hp, hq⟩ := (source_seq a p q h k).mp hr
      exact ⟨_, ip.1 _ _ hp, iq.1 _ _ hq⟩
    · intro h out hr
      obtain ⟨m, hp, hq⟩ := hr
      obtain ⟨k, hk, he⟩ := ip.2 _ _ hp
      subst m
      obtain ⟨l, hl, hf⟩ := iq.2 _ _ hq
      exact ⟨l, hl, (source_seq a p q h l).mpr ⟨k, he, hf⟩⟩
  | star p ip =>
    have paths := rtc_simulates (encodeHist a enc) _ _ ip
    constructor
    · intro h k hr
      exact paths.1 _ _ ((source_star a p h k).mp hr)
    · intro h out hr
      obtain ⟨k, hk, hp⟩ := paths.2 _ _ hr
      exact ⟨k, hk, (source_star a p h k).mpr hp⟩
