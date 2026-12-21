import Route

open RouteExample DyNetKAT.NetKAT.Full

def main : IO Unit := do
  let positive := regionCheck (compile direct) (compile repeated)
  let negative := regionCheck (compile via) (compile bypass)
  unless positive && !negative do
    throw (IO.userError "Unexpected route verdict")
  IO.println s!"direct versus repeated: {positive}"
  IO.println s!"via versus bypass: {negative}"
