import DyNetKATLean.Core.Equations
import NetKATLean.Core.SPP

/-! Opt-in comparison of two NetKAT prefixes with the same DyNetKAT continuation.
This does not decide equivalence of arbitrary communicating processes. -/
namespace DyNetKAT.DyNetKAT.PacketPrefixCheck

open DyNetKAT.NetKAT

def check {d n : Nat} (p q : SPP.Policy d n) : Bool := SPP.check p q

theorem check_correct {d n : Nat} (env : RecEnv (FieldDD.schema d n))
    (p q : SPP.Policy d n) (continuation : DyNetKAT (FieldDD.schema d n)) :
    check p q = true ↔ Bisimilar env (.nSeq p continuation) (.nSeq q continuation) := by
  rw [check, SPP.check_correct, ← Equations.historySemantics_iff_nSeq_bisimilar]
  constructor
  · intro h input output
    obtain ⟨x,s⟩ := input
    obtain ⟨y,t⟩ := output
    rw [historySemantics_iff_packetSemantics, historySemantics_iff_packetSemantics, h x y]
  · intro h x y
    have e := h (History.singleton x) (History.singleton y)
    simpa only [historySemantics_singleton_iff_packetSemantics] using e

end DyNetKAT.DyNetKAT.PacketPrefixCheck
