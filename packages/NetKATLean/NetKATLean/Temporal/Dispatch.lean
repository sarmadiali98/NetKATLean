import NetKATLean.Temporal.Compile

/-! Finite dispatch using ordinary full NetKAT packet tests. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {schema : PacketSchema}

/-- Select a branch by the current packet. Branches are silent until
selected. An omitted packet has no output. -/
def dispatch : List schema.Packet → (schema.Packet → Program schema) → Program schema
  | [], _ => .drop
  | x :: xs, branch =>
    .union (.seq (.completeTest x) (branch x)) (dispatch xs branch)

theorem dispatch_correct (xs : List schema.Packet)
    (branch : schema.Packet → Program schema) (h k : History schema.Packet) :
    (denote (dispatch xs branch)).holds h k ↔
      ∃ x, x ∈ xs ∧ h.head = x ∧ (denote (branch x)).holds h k := by
  induction xs with
  | nil =>
    change False ↔ _
    simp
  | cons x xs ih =>
    change ((∃ m, (holdsComplete x h.head ∧ h = m) ∧
        (denote (branch x)).holds m k) ∨
      (denote (dispatch xs branch)).holds h k) ↔ _
    rw [ih]
    constructor
    · intro hr
      rcases hr with ⟨m, ⟨hx, hm⟩, hb⟩ | hr
      · subst m
        exact ⟨x, List.mem_cons_self, (holdsComplete_iff_eq _ _).mp hx, hb⟩
      · obtain ⟨y, hy, he, hb⟩ := hr
        exact ⟨y, List.mem_cons_of_mem _ hy, he, hb⟩
    · rintro ⟨y, hy, he, hb⟩
      rcases List.mem_cons.mp hy with rfl | hy
      · exact Or.inl ⟨h, ⟨(holdsComplete_iff_eq _ _).mpr he, rfl⟩, hb⟩
      · exact Or.inr ⟨y, hy, he, hb⟩

end TemporalNetKAT
