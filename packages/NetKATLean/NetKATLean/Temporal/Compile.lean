import NetKATLean.Temporal.Policy
import NetKATLean.Full.Semantics

/-! Compositional compilation, parameterized by implementations of tests
and updates. Temporal test implementation requires a separate state
representation and projection proof. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT (History PacketSchema)
open DyNetKAT.NetKAT.Full (Program denote)

variable {α : Type}

theorem rel_nonempty (p : Policy α) (h k : List α)
    (run : Rel p h k) : k ≠ [] := by
  induction p generalizing h k with
  | test a =>
    obtain ⟨ha, eq⟩ := run
    subst k
    exact sat_nonempty _ _ ha
  | update f =>
    obtain ⟨x, xs, _, rfl⟩ := run
    exact List.cons_ne_nil _ _
  | union p q ip iq =>
    exact run.elim (ip _ _) (iq _ _)
  | seq p q ip iq =>
    obtain ⟨m, _, hm⟩ := run
    exact iq _ _ hm
  | star p ih =>
    obtain ⟨hh, hr⟩ := run
    induction hr with
    | refl => exact hh
    | tail _ step _ => exact ih _ _ step

theorem history_ext {h k : History α} (eq : h.toList = k.toList) :
    h = k := by
  cases h with
  | mk x xs =>
    cases k with
    | mk y ys =>
      obtain ⟨rfl, rfl⟩ := List.cons.inj eq
      rfl

def liftRel (r : List α → List α → Prop)
    (h k : History α) : Prop := r h.toList k.toList

theorem rtc_lift (r : List α → List α → Prop)
    (nonempty : ∀ h k, r h k → k ≠ []) (h k : History α) :
    Relation.ReflTransGen (liftRel r) h k ↔
      Relation.ReflTransGen r h.toList k.toList := by
  constructor
  · intro hr
    induction hr with
    | refl => exact .refl
    | tail _ step ih => exact ih.tail step
  · intro hr
    have aux : ∀ {ls}, Relation.ReflTransGen r h.toList ls →
        ∃ m : History α, m.toList = ls ∧ Relation.ReflTransGen (liftRel r) h m := by
      intro ls path
      induction path with
      | refl => exact ⟨h, rfl, .refl⟩
      | @tail ls ls' path edge ih =>
        obtain ⟨m, hm, hp⟩ := ih
        have hn := nonempty _ _ edge
        cases ls' with
        | nil => exact (hn rfl).elim
        | cons x xs =>
          refine ⟨⟨x, xs⟩, rfl, hp.tail ?_⟩
          change r m.toList (x :: xs)
          rw [hm]
          exact edge
    obtain ⟨m, hm, hp⟩ := aux hr
    have : m = k := history_ext hm
    exact this ▸ hp

/-- Compile the policy structure, given target implementations of its
primitive tests and updates. -/
def compile {schema : PacketSchema}
    (testCode : Formula schema.Packet → Program schema)
    (updateCode : (schema.Packet → schema.Packet) → Program schema) :
    Policy schema.Packet → Program schema
  | .test a => testCode a
  | .update f => updateCode f
  | .union p q => .union (compile testCode updateCode p) (compile testCode updateCode q)
  | .seq p q => .seq (compile testCode updateCode p) (compile testCode updateCode q)
  | .star p => .star (compile testCode updateCode p)

/-- Composition preserves correctness of the supplied primitive translations. -/
theorem compile_correct {schema : PacketSchema}
    (testCode : Formula schema.Packet → Program schema)
    (updateCode : (schema.Packet → schema.Packet) → Program schema)
    (tests : ∀ a h k, (denote (testCode a)).holds h k ↔
      Rel (.test a) h.toList k.toList)
    (updates : ∀ f h k, (denote (updateCode f)).holds h k ↔
      Rel (.update f) h.toList k.toList)
    (p : Policy schema.Packet) (h k : History schema.Packet) :
    (denote (compile testCode updateCode p)).holds h k ↔ Rel p h.toList k.toList := by
  induction p generalizing h k with
  | test a => exact tests a h k
  | update f => exact updates f h k
  | union p q ip iq =>
    change ((denote (compile testCode updateCode p)).holds h k ∨
      (denote (compile testCode updateCode q)).holds h k) ↔ _
    rw [ip, iq]
    rfl
  | seq p q ip iq =>
    change (∃ m, (denote (compile testCode updateCode p)).holds h m ∧
      (denote (compile testCode updateCode q)).holds m k) ↔ _
    constructor
    · rintro ⟨m, hp, hq⟩
      exact ⟨_, (ip _ _).mp hp, (iq _ _).mp hq⟩
    · rintro ⟨m, hp, hq⟩
      have hn := rel_nonempty p _ _ hp
      cases m with
      | nil => exact (hn rfl).elim
      | cons x xs => exact ⟨⟨x, xs⟩, (ip _ _).mpr hp, (iq _ _).mpr hq⟩
  | star p ih =>
    change Relation.ReflTransGen
      (denote (compile testCode updateCode p)).holds h k ↔ _
    have eq : (denote (compile testCode updateCode p)).holds = liftRel (Rel p) := by
      funext x y
      exact propext (ih x y)
    rw [eq, rtc_lift (Rel p) (rel_nonempty p)]
    exact ⟨fun hr => ⟨h.toList_ne_nil, hr⟩, fun hr => hr.2⟩

end TemporalNetKAT
