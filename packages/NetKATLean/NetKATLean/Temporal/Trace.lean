import NetKATLean.Temporal.Since
import NetKATLean.Full.Trace

/-! Connect the past-time monitor to full NetKAT traces. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT.Full

variable {schema : DyNetKAT.NetKAT.PacketSchema}

/-- A monitor consuming emitted snapshots agrees with the past-time
specification on those snapshots. The same execution realizes the history
specified by the full NetKAT denotation. The initial history tail is excluded
from the monitor input. -/
theorem trace_monitor_correct (p : Program schema) (x y : schema.Packet)
    (snapshots : List schema.Packet) (keep trigger : schema.Packet → Bool)
    (execution : Emits p x snapshots y) (tail : List schema.Packet) :
    (run keep trigger snapshots = true ↔ Since keep trigger snapshots.reverse) ∧
      (denote p).holds ⟨x, tail⟩ (traceOutput tail snapshots y) :=
  ⟨run_correct _ _ _, execution.sound tail⟩

end TemporalNetKAT
