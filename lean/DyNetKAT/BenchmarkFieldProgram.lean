import NetKATLean.Core.FieldProgram
import NetKATLean.Core.SingletonProduct
import NetKATLean.Core.PacketProjection

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.SPP

private def flipProgram : FieldProgram.Program 3 :=
  .union (.union (.seq (.test 0) (.assign 1)) (.seq (.test 1) (.assign 0))) (.test 2)

private def measureFieldCompilation (d count : Nat) (candidate : Bool) : IO Nat := do
  let start ← IO.monoNanosNow
  let mut checksum : UInt64 := 0
  for round in [:count] do
    for field in List.finRange d do
      -- Rotate the field order between rounds.
      let f : Fin d := ⟨(field.val + round) % d, by
        have h : 0 < d := Nat.zero_lt_of_lt field.isLt
        exact Nat.mod_lt _ h⟩
      let node := if candidate then
          ((FieldProgram.compile f flipProgram).run {}).1.val
        else
          ((SPP.compile (FieldProgram.emit f flipProgram)).run {}).1.val
      checksum := checksum ^^^ fingerprint node
  let stop ← IO.monoNanosNow
  IO.eprintln s!"checksum={checksum}"
  return stop - start

private def measureImage (d count : Nat) (h : 0 < d) (candidate : Bool) : IO Nat := do
  let source := ((allPackets (n := 3) d).run {}).1
  let target := ((SPP.compile (FieldProgram.emit (⟨0,h⟩ : Fin d) flipProgram)).run {}).1
  have hs : ∀ x y, eval d source.val x y ↔ True := by
    intro x y
    rw [source.property]
  let direct := projectImage d source.val target.val _ hs
  let baseline := forwardImage source target
  let a := (baseline.run {}).1
  let b := (direct.run {}).1
  if !(same d a.val b.val) then
    throw (IO.userError s!"image comparison failed at {d}")
  let other := ((SPP.compile (NetKAT.id : Policy d 3)).run {}).1
  let directOther := projectImage d source.val other.val _ hs
  let baselineOther := forwardImage source other
  let start ← IO.monoNanosNow
  let mut checksum : UInt64 := 0
  for i in [:count] do
    let node := if candidate then
        if i % 2 == 0 then (direct.run {}).1.val else (directOther.run {}).1.val
      else
        if i % 2 == 0 then (baseline.run {}).1.val else (baselineOther.run {}).1.val
    checksum := checksum ^^^ fingerprint node
  let stop ← IO.monoNanosNow
  IO.eprintln s!"image checksum={checksum}"
  return stop - start

private def measureSingleton (k count : Nat) (candidate : Bool) : IO Nat := do
  let d := k+1
  let flip : FieldProgram.Program 2 :=
    .union (.seq (.test 0) (.assign 1)) (.seq (.test 1) (.assign 0))
  let a := ((FieldProgram.compile (0 : Fin d) flip).run {}).1
  let b := ((FieldProgram.compile (0 : Fin d) flip).run {}).1
  let some direct := trySingletonProduct a.val b.val (times k)
    | throw (IO.userError s!"singleton recognition failed at {d}")
  let baseline := times d a.val b.val
  if !(same d (baseline.run {}).1.val (direct.run {}).1.val) then
    throw (IO.userError s!"product comparison failed at {d}")
  let other := unitD (n := 2) d
  let some directOther := trySingletonProduct a.val other (times k)
    | throw (IO.userError s!"second singleton recognition failed at {d}")
  let baselineOther := times d a.val other
  let start ← IO.monoNanosNow
  let mut checksum : UInt64 := 0
  for i in [:count] do
    let node := if candidate then
        if i % 2 == 0 then (direct.run {}).1.val else (directOther.run {}).1.val
      else
        if i % 2 == 0 then (baseline.run {}).1.val else (baselineOther.run {}).1.val
    checksum := checksum ^^^ fingerprint node
  let stop ← IO.monoNanosNow
  IO.eprintln s!"product checksum={checksum}"
  return stop - start

def main (args : List String) : IO Unit := do
  let [countText] := args | throw (IO.userError "usage: netkat-field-program-bench ROUNDS")
  let some count := countText.toNat? | throw (IO.userError "invalid rounds")
  for k in [35, 37, 42] do
    let d := k + 1
    let f : Fin d := ⟨0, by omega⟩
    let a := ((SPP.compile (FieldProgram.emit f flipProgram)).run {}).1
    let b := ((FieldProgram.compile f flipProgram).run {}).1
    if !(same d a.val b.val) then
      throw (IO.userError s!"semantic comparison failed at {d}")
    for candidate in [false,true] do
      let _ ← measureFieldCompilation d 2 candidate
    for round in [:3] do
      for candidate in (if round % 2 == 0 then [false,true] else [true,false]) do
        let elapsed ← measureFieldCompilation d count candidate
        IO.println s!"{d},{round},{candidate},{elapsed}"
  for k in [0, 1, 2, 3] do
    let d := k+1
    for candidate in [false,true] do
      let _ ← measureImage d 2 (by omega) candidate
    for round in [:3] do
      for candidate in (if round % 2 == 0 then [false,true] else [true,false]) do
        let elapsed ← measureImage d count (by omega) candidate
        IO.println s!"image-{d},{round},{candidate},{elapsed}"
  for k in [0, 7, 15, 31] do
    for candidate in [false,true] do
      let _ ← measureSingleton k 2 candidate
    for round in [:3] do
      for candidate in (if round % 2 == 0 then [false,true] else [true,false]) do
        let elapsed ← measureSingleton k count candidate
        IO.println s!"product-{k+1},{round},{candidate},{elapsed}"
