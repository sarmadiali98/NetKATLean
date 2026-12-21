import DyNetKAT.Frontend.V11Batch
open DyNetKAT.Frontend.V11

private def checked (x : Except String α) : IO α :=
  match x with
  | .ok v => pure v
  | .error e => throw (IO.userError e)

private def span (tag : String) (a b : Nat) : IO Unit :=
  IO.eprintln s!"{tag} {a} {b}"

def main (args : List String) : IO UInt32 := do
  let seed :: paths := args | return 2
  let a ← IO.monoNanosNow
  let job ← checked (load (← IO.FS.readFile seed))
  let paths := if paths.isEmpty then [seed] else paths
  let groups ← paths.mapM fun path => do
    if path == seed then return (path, job.queries)
    let raw ← checked (decode (← IO.FS.readFile path) >>= parseInput)
    let sig := fun d : Domains => d.toList.map fun f => (f.name, f.cardinality)
    unless sig (inferDomains raw) == sig job.domains do
      throw (IO.userError s!"Domain mismatch: {path}")
    let selected ← raw.queries.mapM fun r => do
      let [q] := job.queries.filter (fun q =>
        q.packetKey == r.packetKey && q.expression == r.expression &&
        q.depth == r.depth && q.operand == r.operand &&
        (match q.kind, r.kind with
         | .reachability a, .reachability b => a == b
         | .waypoint _, .waypoint _ => true
         | _, _ => false))
        | throw (IO.userError s!"Query mismatch: {path}")
      return { q with index := r.index }
    return (path, selected)
  let b ← IO.monoNanosNow
  let prepared ← checked (prepare job)
  let c ← IO.monoNanosNow
  span "load" a b
  span "prepare" b c
  let mut code : UInt32 := 0
  for (path, queries) in groups do
    let start ← IO.monoNanosNow
    let reports := queries.map (reportQuery job (.ok prepared))
    let stop ← IO.monoNanosNow
    span path start stop
    for report in reports do
      IO.println ((Lean.Json.mkObj [("input", .str path), ("result", report.json)]).compress)
      code := max code report.exitCode
  return code
