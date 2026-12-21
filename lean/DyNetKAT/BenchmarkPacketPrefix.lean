import DyNetKATLean.PacketPrefixCheck

open DyNetKAT DyNetKAT.NetKAT
open DyNetKAT.DyNetKAT

private def parsePolicy (d n : Nat) (line : String) : Except String (SPP.Policy d n) := do
  let mut stack : List (SPP.Policy d n) := []
  for token in line.splitOn " " do
    stack ← match token, stack with
      | "zero", _ => pure (.drop :: stack)
      | "one", _ => pure (.id :: stack)
      | "star", p :: rest => pure (.star p :: rest)
      | "seq", q :: p :: rest => pure (.seq p q :: rest)
      | "union", q :: p :: rest => pure (.union p q :: rest)
      | _, _ => do
        let [op, field, value] := token.splitOn ":" | throw s!"Invalid token: {token}"
        let some f := field.toNat? | throw s!"Invalid field: {field}"
        let some v := value.toNat? | throw s!"Invalid value: {value}"
        if hf : f < d then
          if hv : v < n then
            let field : Fin d := ⟨f, hf⟩
            let value : Fin n := ⟨v, hv⟩
            let p : SPP.Policy d n ← match op with
              | "test" => pure (NetKAT.fieldTestFor field value)
              | "set" => pure (.assign1 field value)
              | _ => throw s!"Invalid operation: {op}"
            pure (p :: stack)
          else throw s!"Value out of range: {v}"
        else throw s!"Field out of range: {f}"
  let [p] := stack | throw "Expected one policy"
  return p

def main (args : List String) : IO Unit := do
  let [path, warm, count] := args | throw (IO.userError "usage: benchmark INPUT WARMUP SAMPLES")
  let some warmup := warm.toNat? | throw (IO.userError "Invalid warmup")
  let some samples := count.toNat? | throw (IO.userError "Invalid sample count")
  let lines := (← IO.FS.readFile path).trim.splitOn "\n"
  let stdout ← IO.getStdout
  let result ← IO.mkRef false
  stdout.putStrLn "case,sample,verdict,checker_ns"
  for line in lines do
    let [name, dt, nt, left, right] := line.splitOn "\t" | throw (IO.userError "Invalid row")
    let some d := dt.toNat? | throw (IO.userError "Invalid field count")
    let some n := nt.toNat? | throw (IO.userError "Invalid value count")
    let p ← IO.ofExcept (parsePolicy d n left)
    let q ← IO.ofExcept (parsePolicy d n right)
    for _ in [:warmup] do
      result.set (PacketPrefixCheck.check p q)
    for i in [:samples] do
      let start ← IO.monoNanosNow
      result.set (PacketPrefixCheck.check p q)
      let stop ← IO.monoNanosNow
      let verdict ← result.get
      stdout.putStrLn s!"{name},{i},{verdict},{stop-start}"
    stdout.flush
