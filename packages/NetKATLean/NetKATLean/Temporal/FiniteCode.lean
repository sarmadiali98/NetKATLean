import NetKATLean.Temporal.WritePacket

/-! Compile finite packet functions and predicates using full NetKAT. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {schema : PacketSchema}

theorem writeAll_correct (fields : List schema.Field)
    (complete : ∀ f, f ∈ fields) (p : schema.Packet) (h k : History schema.Packet) :
    (denote (writeFields fields p)).holds h k ↔ k = ⟨p, h.tail⟩ := by
  have eq : writes fields p h.head = p := by
    funext f
    exact writes_at _ _ _ _ (complete f)
  rw [writeFields_correct, eq]

def transformCode (fields : List schema.Field) (packets : List schema.Packet)
    (f : schema.Packet → schema.Packet) : Program schema :=
  .seq .dup (dispatch packets (fun p => writeFields fields (f p)))

theorem transformCode_correct (fields : List schema.Field)
    (packets : List schema.Packet) (hf : ∀ f, f ∈ fields)
    (hp : ∀ p, p ∈ packets) (f : schema.Packet → schema.Packet)
    (h k : History schema.Packet) :
    (denote (transformCode fields packets f)).holds h k ↔
      Rel (.update f) h.toList k.toList := by
  change (∃ m : History schema.Packet, m = h.prepend h.head ∧
    (denote (dispatch packets (fun p => writeFields fields (f p)))).holds m k) ↔ _
  simp only [dispatch_correct, writeAll_correct fields hf]
  cases h with
  | mk x xs =>
    cases k with
    | mk y ys =>
      simp [Rel, History.prepend, History.toList, hp]

def predicateCode (packets : List schema.Packet)
    (p : schema.Packet → Bool) : Program schema :=
  dispatch packets (fun x => if p x then .id else .drop)

theorem predicateCode_correct (packets : List schema.Packet)
    (hp : ∀ p, p ∈ packets) (p : schema.Packet → Bool)
    (h k : History schema.Packet) :
    (denote (predicateCode packets p)).holds h k ↔
      p h.head = true ∧ k = h := by
  rw [predicateCode, dispatch_correct]
  constructor
  · rintro ⟨x, _, he, hb⟩
    subst x
    by_cases ht : p h.head = true
    · simp [ht, denote] at hb
      exact ⟨ht, hb.symm⟩
    · simp [ht, denote] at hb
  · rintro ⟨ht, he⟩
    subst k
    exact ⟨h.head, hp _, rfl, by simp [ht, denote]⟩

end TemporalNetKAT
