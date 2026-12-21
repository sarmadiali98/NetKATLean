import NetKATLean.Temporal.Compile

/-! Concrete translations for field updates and current-packet tests. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {schema : PacketSchema}

/-- Dup before assignment retains the old head as the new history tail. -/
def fieldUpdate (f : schema.Field) (v : schema.Value f) : Program schema :=
  .seq .dup (.assign1 f v)

theorem fieldUpdate_correct (f : schema.Field) (v : schema.Value f)
    (h k : History schema.Packet) :
    (denote (fieldUpdate f v)).holds h k ↔
      Rel (.update (schema.model.update f v)) h.toList k.toList := by
  cases h with
  | mk x xs =>
    cases k with
    | mk y ys =>
      change (∃ m : History schema.Packet,
        m = (⟨x, xs⟩ : History _).prepend x ∧
          (⟨y, ys⟩ : History _) = ⟨schema.model.update f v m.head, m.tail⟩) ↔ _
      simp [History.prepend, History.toList, Rel]

theorem atomTest_correct (f : schema.Packet → Bool) (a : Predicate schema)
    (same : ∀ x, a.eval x = f x) (h k : History schema.Packet) :
    (denote (.test a)).holds h k ↔ Rel (.test (.atom f)) h.toList k.toList := by
  cases h with
  | mk x xs =>
    cases k with
    | mk y ys =>
      simp [denote, KATLean.Rel.test, KATLean.Rel.holds, Rel, Sat, History.toList, satHistory_iff_eval, same, and_comm]
      intro _
      exact and_congr eq_comm eq_comm

end TemporalNetKAT
