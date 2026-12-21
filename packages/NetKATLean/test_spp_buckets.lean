import NetKATLean.Core.SPP

open DyNetKAT.NetKAT.SPP

-- Bucket order is preserved even when keys repeat.
#guard ((outputBuckets (n := 2) [(0, 3), (1, 4), (0, 5)])[(0 : Fin 2)]?).getD [] == [3, 5]

-- Exercise a list longer than the recursive implementation could safely handle.
#guard (((outputBuckets (n := 1) ((List.range 20000).map (fun i => (0, i))))[(0 : Fin 1)]?).getD []).length == 20000

example {n : Nat} {α : Type} (j : Fin n) (i : α) (pairs : List (Fin n × α)) :
    outputBuckets ((j, i) :: pairs) =
      (outputBuckets pairs).insert j (i :: ((outputBuckets pairs)[j]?).getD []) :=
  outputBuckets_cons j i pairs
