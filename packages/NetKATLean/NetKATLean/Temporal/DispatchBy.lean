import NetKATLean.Temporal.FiniteCode

/-! Finite dispatch with keys in a separate type. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {schema : PacketSchema} {K : Type}

def dispatchBy (keys : List K) (key : K → schema.Packet)
    (branch : K → Program schema) : Program schema :=
  match keys with
  | [] => .drop
  | x :: xs => .union (.seq (.completeTest (key x)) (branch x))
      (dispatchBy xs key branch)

theorem dispatchBy_correct (keys : List K) (key : K → schema.Packet)
    (branch : K → Program schema) (h k : History schema.Packet) :
    (denote (dispatchBy keys key branch)).holds h k ↔
      ∃ x, x ∈ keys ∧ h.head = key x ∧ (denote (branch x)).holds h k := by
  induction keys with
  | nil =>
    change False ↔ _
    simp
  | cons x xs ih =>
    change ((∃ m, (holdsComplete (key x) h.head ∧ h = m) ∧
        (denote (branch x)).holds m k) ∨
      (denote (dispatchBy xs key branch)).holds h k) ↔ _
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
