import NetKATLean.Temporal

open TemporalNetKAT DyNetKAT.NetKAT DyNetKAT.NetKAT.Full

private def nodes {s : PacketSchema} : Program s → Nat
  | .union p q | .seq p q => 1 + nodes p + nodes q
  | .star p => 1 + nodes p
  | _ => 1

private abbrev P := FieldDD.Pkt 2 2
private def atom0 : Formula P := .atom (fun p => p 0 == 0)
private def prev0 : Formula P := .previous atom0
private def flipPacket : P → P := fun p i => if p i == 0 then 1 else 0
private def x : P := fun _ => 0

private def workload (name : String) : Formula P × GuardedPolicy P × Bool :=
  match name with
  | "one" => (atom0, .guard, false)
  | "two" => (atom0, .seq .guard .guard, false)
  | "three" => (atom0, .seq .guard (.seq .guard .guard), false)
  | "previous" => (prev0, .seq (.update flipPacket) (.seq .guard .guard), false)
  | "nested" => (.previous prev0, .seq (.update flipPacket) (.seq (.update flipPacket) .guard), false)
  | "previous-miss" => (prev0, .seq .guard (.update flipPacket), true)
  | "loop" => (atom0, .star (.seq (.update flipPacket) .guard), false)
  | _ => (atom0, .guard, false)

def main (args : List String) : IO Unit := do
  let name := (args[0]?).getD "one"
  let mode := (args[1]?).getD "shared"
  unless ["one", "two", "three", "previous", "nested", "previous-miss", "loop"].contains name do
    throw (IO.userError "Unknown workload")
  unless ["shared", "baseline"].contains mode do
    throw (IO.userError "Unknown mode")
  let (a, p, expected) := workload name
  let q := source a p
  let fs := guards q
  let b := bundle fs
  let w := if mode == "shared" then width a else width b
  let start ← IO.monoNanosNow
  let count := if mode == "shared" then
      nodes (uniformIndexedCode a (fun _ => value a) (sharedPolicy p))
    else nodes (uniformIndexedCode b (readIndex fs) (number q))
  -- Force the syntax traversal before recording its elapsed time.
  let count ← IO.ofExcept (if count > 0 then .ok count else .error "empty program")
  let compiled ← IO.monoNanosNow
  let result := if mode == "shared" then sharedGuardCheckAt a p x else temporalCheckAt q x
  let result ← IO.ofExcept (if result == expected then .ok result else .error s!"unexpected {name} verdict")
  let checked ← IO.monoNanosNow
  IO.println s!"{name},{mode},{w},{count},{compiled-start},{checked-compiled},{result}"
