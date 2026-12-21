import NetKATLean.Temporal.Annotation

/-! Simulation for policies whose temporal guards share one monitor. -/
namespace TemporalNetKAT

variable {α β : Type}

/-- A policy with a fixed temporal guard. All occurrences share its memory. -/
inductive GuardedPolicy (α : Type) where
  | guard
  | update (f : α → α)
  | union (p q : GuardedPolicy α)
  | seq (p q : GuardedPolicy α)
  | star (p : GuardedPolicy α)

def source (a : Formula α) : GuardedPolicy α → Policy α
  | .guard => .test a
  | .update f => .update f
  | .union p q => .union (source a p) (source a q)
  | .seq p q => .seq (source a p) (source a q)
  | .star p => .star (source a p)

def tracked (a : Formula α) : GuardedPolicy α → Policy (α × Memory a)
  | .guard => .test (.atom (fun p => value a p.2))
  | .update f => .update (trackedUpdate a f)
  | .union p q => .union (tracked a p) (tracked a q)
  | .seq p q => .seq (tracked a p) (tracked a q)
  | .star p => .star (tracked a p)

/-- Forward simulation and absence of additional target outputs. -/
def Simulates (enc : α → β)
    (r : α → α → Prop) (s : β → β → Prop) : Prop :=
  (∀ h k, r h k → s (enc h) (enc k)) ∧
  (∀ h out, s (enc h) out → ∃ k, out = enc k ∧ r h k)

theorem rtc_simulates (enc : α → β)
    (r : α → α → Prop) (s : β → β → Prop)
    (sim : Simulates enc r s) :
    Simulates enc (Relation.ReflTransGen r) (Relation.ReflTransGen s) := by
  constructor
  · intro h k path
    induction path with
    | refl => exact .refl
    | tail _ edge ih => exact ih.tail (sim.1 _ _ edge)
  · intro h out path
    have aux : ∀ {u v}, Relation.ReflTransGen s u v →
        ∀ h, u = enc h → ∃ k, v = enc k ∧ Relation.ReflTransGen r h k := by
      intro u v path
      induction path with
      | refl => exact fun h eq => ⟨h, eq, .refl⟩
      | tail _ edge ih =>
        intro h eq
        obtain ⟨m, hm, hp⟩ := ih h eq
        subst_vars
        obtain ⟨k, hk, he⟩ := sim.2 _ _ edge
        exact ⟨k, hk, hp.tail he⟩
    exact aux path h rfl

theorem tracked_simulates (a : Formula α) (p : GuardedPolicy α) :
    Simulates (annotate a) (Rel (source a p)) (Rel (tracked a p)) := by
  induction p with
  | guard =>
    constructor
    · intro h k hr
      obtain ⟨ha, eq⟩ := hr
      subst k
      have hn := sat_nonempty _ _ ha
      cases h with
      | nil => exact (hn rfl).elim
      | cons x xs =>
        exact ⟨(trackedTest_correct a x xs).mpr ha, rfl⟩
    · intro h out hr
      obtain ⟨ha, he⟩ := hr
      subst out
      cases h with
      | nil => exact (sat_nonempty _ _ ha rfl).elim
      | cons x xs => exact ⟨_, rfl, (trackedTest_correct a x xs).mp ha, rfl⟩
  | update f =>
    constructor
    · intro h k hr
      obtain ⟨x, xs, he, ho⟩ := hr
      subst h
      exact (trackedUpdate_correct a f x xs k).mpr ⟨x, xs, rfl, ho⟩
    · intro h out hr
      cases h with
      | nil =>
        obtain ⟨x, xs, he, _⟩ := hr
        cases he
      | cons x xs =>
        have he : out = annotate a (f x :: x :: xs) := by
          obtain ⟨y, ys, hy, ho⟩ := hr
          have eq := List.cons.inj hy
          obtain ⟨rfl, rfl⟩ := eq
          rw [ho]
          change trackedUpdate a f (x, historyMemory a (x :: xs)) ::
            annotate a (x :: xs) = _
          rw [annotate_update]
          rfl
        exact ⟨_, he, (update_cons f x xs _).mpr rfl⟩
  | union p q ip iq =>
    constructor
    · intro h k hr
      exact hr.elim (fun hp => Or.inl (ip.1 _ _ hp))
        (fun hq => Or.inr (iq.1 _ _ hq))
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
    · rintro h k ⟨m, hp, hq⟩
      exact ⟨_, ip.1 _ _ hp, iq.1 _ _ hq⟩
    · rintro h out ⟨m, hp, hq⟩
      obtain ⟨k, hk, he⟩ := ip.2 _ _ hp
      subst m
      obtain ⟨l, hl, hf⟩ := iq.2 _ _ hq
      exact ⟨l, hl, _, he, hf⟩
  | star p ip =>
    have paths := rtc_simulates (annotate a) _ _ ip
    have nonempty : ∀ h : List α, annotate a h ≠ [] ↔ h ≠ [] := by
      intro h
      cases h <;> simp [annotate]
    constructor
    · rintro h k ⟨hn, hp⟩
      exact ⟨(nonempty _).mpr hn, paths.1 _ _ hp⟩
    · rintro h out ⟨hn, hp⟩
      obtain ⟨k, hk, he⟩ := paths.2 _ _ hp
      exact ⟨k, hk, (nonempty _).mp hn, he⟩

end TemporalNetKAT
