import NetKATLean.Temporal.Safety

/-! Transport complete output histories between inputs with the same head. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {schema : PacketSchema}

theorem output_trace_iff (p : Program schema) (x y : schema.Packet)
    (tail snaps : List schema.Packet) :
    (denote p).holds ⟨x, tail⟩ (traceOutput tail snaps y) ↔ Emits p x snaps y := by
  constructor
  · intro hr
    obtain ⟨ss, he, eq⟩ := (denote_iff_emits p _ _).mp hr
    have tails := congrArg History.tail eq
    change snaps.reverse ++ tail = ss.reverse ++ tail at tails
    have rev : snaps.reverse = ss.reverse := List.append_cancel_right tails
    have same : snaps = ss := List.reverse_injective rev
    subst ss
    exact he
  · intro he
    exact he.sound tail

theorem behavior_at_head (p q : Program schema) (x : schema.Packet)
    (same : ∀ k, (denote p).holds ⟨x, []⟩ k ↔ (denote q).holds ⟨x, []⟩ k)
    (h k : History schema.Packet) (hx : h.head = x) :
    (denote p).holds h k ↔ (denote q).holds h k := by
  have transfer : ∀ (p q : Program schema),
      (∀ k, (denote p).holds ⟨x, []⟩ k → (denote q).holds ⟨x, []⟩ k) →
      (denote p).holds h k → (denote q).holds h k := by
    intro p q inc run
    obtain ⟨ss, he, eq⟩ := (denote_iff_emits p h k).mp run
    have hp : Emits p x ss k.head := hx ▸ he
    have hr := inc _ (hp.sound [])
    have hq : Emits q x ss k.head := (output_trace_iff q x k.head [] ss).mp hr
    have out := hq.sound h.tail
    rw [← hx] at out
    exact eq.symm ▸ out
  exact ⟨transfer p q (fun k => (same k).mp),
    transfer q p (fun k => (same k).mpr)⟩

end TemporalNetKAT
