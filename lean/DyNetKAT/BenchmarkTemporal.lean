import NetKATLean.Temporal

open KATLean KATLean.Native
open DyNetKAT.NetKAT.Full
open DyNetKAT.NetKAT
open TemporalNetKAT

-- The original exhaustive guard dispatch, retained for paired measurements.
private def assertionEnumerated {d n : Nat} (p : Policy (FieldDD.Pkt d n))
    (a : Formula (FieldDD.Pkt d n)) (x : FieldDD.Pkt d n) : Bool :=
  let q := Policy.seq p (.test (.neg a))
  let b := bundle (guards q)
  let code := indexedCode (schema := FieldDD.schema (d+1) (n+width b)) b (uniformPack b) (readIndex (guards q))
    (uniformKeys b) (List.finRange (d+1)) (number q)
  regionCheck (.seq (.completeTest (uniformPack b (x, historyMemory b [x]))) code) .drop

-- The field-only compiler with full packet writes, retained for comparison.
private def assertionFullWrite {d n : Nat} (p : Policy (FieldDD.Pkt d n))
    (a : Formula (FieldDD.Pkt d n)) (x : FieldDD.Pkt d n) : Bool :=
  let q := Policy.seq p (.test (.neg a))
  let b := bundle (guards q)
  let code := uniformGuardCode b (readIndex (guards q)) (number q)
  regionCheck (.seq (.completeTest (uniformPack b (x, historyMemory b [x]))) code) .drop

-- The sparse compiler before packet-independent update factoring.
private def assertionSparse {d n : Nat} (p : Policy (FieldDD.Pkt d n))
    (a : Formula (FieldDD.Pkt d n)) (x : FieldDD.Pkt d n) : Bool :=
  let q := Policy.seq p (.test (.neg a))
  let b := bundle (guards q)
  let code := sparseCode b (readIndex (guards q)) (number q)
  regionCheck (.seq (.completeTest (uniformPack b (x, historyMemory b [x]))) code) .drop

private def runCase {d n : Nat} (p : Policy (FieldDD.Pkt d n))
    (a : Formula (FieldDD.Pkt d n)) (x : FieldDD.Pkt d n)
    (expected : Bool) (count : Nat) (name : String) (mode : String) : IO Unit := do
  let result ← IO.mkRef false
  let stdout ← IO.getStdout
  for i in [:count] do
    let start ← IO.monoNanosNow
    result.set (if mode == "enumerated" then assertionEnumerated p a x
      else if mode == "full-write" then assertionFullWrite p a x
      else if mode == "sparse" then assertionSparse p a x else assertionCheck p a x)
    let stop ← IO.monoNanosNow
    let actual ← result.get
    unless actual == expected do
      throw (IO.userError s!"{name}: unexpected verdict {actual}")
    stdout.putStrLn s!"{name},{i},{actual},{stop-start}"
    stdout.flush

-- Held-out policies use data-dependent updates and unbounded finite iteration.
private def heldOut (count : Nat) (mode : String) : IO Unit := do
  let zero : FieldDD.Pkt 1 2 := fun _ => 0
  let flip : FieldDD.Pkt 1 2 → FieldDD.Pkt 1 2 :=
    fun p i => if p i == 0 then 1 else 0
  let one : Formula (FieldDD.Pkt 1 2) := .atom (fun p => p 0 == 1)
  let isZero : Formula (FieldDD.Pkt 1 2) := .atom (fun p => p 0 == 0)
  let twice : Policy (FieldDD.Pkt 1 2) := .seq (.update flip) (.update flip)
  runCase twice (.previous one) zero true count "flip-previous" mode
  runCase twice (.previous (.previous isZero)) zero true count "flip-nested" mode
  runCase twice (.both (.previous one) (.previous (.previous isZero)))
    zero true count "flip-conjunction" mode
  let loop : Policy (FieldDD.Pkt 1 2) := .seq (.update flip) (.star (.update flip))
  runCase loop (.since (.atom (fun _ => true)) one) zero true count "flip-loop-ever" mode
  runCase (.star (.update flip)) (.since (.atom (fun _ => true)) one)
    zero false count "flip-loop-missing" mode
  let start : FieldDD.Pkt 2 2 := fun i => if i == 0 then 0 else 1
  let swap : FieldDD.Pkt 2 2 → FieldDD.Pkt 2 2 :=
    fun p i => if i == 0 then p 1 else p 0
  let first : Formula (FieldDD.Pkt 2 2) := .atom (fun p => p 0 == 1)
  runCase (.seq (.update swap) (.update swap)) (.previous first)
    start true count "swap-previous" mode
  runCase (.update swap) (.previous first) start false count "swap-initial" mode

def main (args : List String) : IO Unit := do
  let count := (args.head?.bind String.toNat?).getD 3
  let mode := args[1]?.getD "field"
  if args[2]? == some "held-out" then
    IO.println "case,sample,verdict,checker_ns"
    heldOut count mode
    return
  let x : FieldDD.Pkt 1 2 := fun _ => 0
  let one : FieldDD.Pkt 1 2 := fun _ => 1
  let atom : Formula (FieldDD.Pkt 1 2) := .atom (fun p => p 0 == 1)
  let move : Policy (FieldDD.Pkt 1 2) := .update (fun _ => one)
  let previous := Formula.previous atom
  let ever := Formula.since (.atom (fun _ => true)) atom
  let route := Policy.seq move (.update (fun _ => x))
  IO.println "case,sample,verdict,checker_ns"
  runCase move atom x true count "current" mode
  runCase route previous x true count "previous" mode
  runCase route ever x true count "ever" mode
  runCase (.update (fun _ => x)) ever x false count "missing-waypoint" mode
  let x2 : FieldDD.Pkt 2 2 := fun _ => 0
  let one2 : FieldDD.Pkt 2 2 := fun _ => 1
  let atom2 : Formula (FieldDD.Pkt 2 2) := .atom (fun p => p 1 == 1)
  let route2 : Policy (FieldDD.Pkt 2 2) :=
    .seq (.update (fun _ => one2)) (.update (fun _ => x2))
  runCase route2 (.previous atom2) x2 true count "previous-two-fields" mode
