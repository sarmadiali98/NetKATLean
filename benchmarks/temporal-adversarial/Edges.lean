import NetKATLean.Temporal

open TemporalNetKAT DyNetKAT.NetKAT
abbrev Packet := FieldDD.Pkt 2 2
abbrev F := Formula Packet
abbrev P := Policy Packet

private def initial (src pt : Fin 2) : Packet := fun i => if i = 0 then src else pt
private def src0 : F := .atom (fun p => p 0 == 0)
private def pt1 : F := .atom (fun p => p 1 == 1)

private def check (name : String) (policy : P) (packet : Packet) (expected : Bool) : IO Unit := do
  let actual := !(temporalCheckAt policy packet)
  unless actual == expected do
    throw (IO.userError s!"{name}: Lean disagrees with expected source verdict")
  IO.println s!"{name},{actual}"

def main : IO Unit := do
  check "repeated-write" (.seq (setField 0 0) (.seq (.test (.previous src0)) (setField 0 0)))
    (initial 0 0) true
  check "previous-after-star" (.seq (.star (setField 0 0))
    (.seq (.test (.previous src0)) (setField 0 0))) (initial 1 1) true
  check "negated-port" (.test (.neg pt1)) (initial 0 1) false
  check "negated-source" (.test (.neg src0)) (initial 0 1) false
  check "negated-conjunction" (.test (.neg (.both pt1 (.atom (fun p => p 0 == 1)))))
    (initial 1 1) false
