import NetKATLean.StacKAT

open StacKAT
namespace ScopedSaveExample

abbrev S := Scoped (Fin 2) (Fin 3)

-- Restore field 0 while retaining the update to field 1.
def saved : S := .save 0 (.base (.seq (.assign 0 2) (.assign 1 1)))
def expected : S := .base (.assign 1 1)
def different : S := .base .one

theorem checker_contract (a b : S) :
    Scoped.check a b = true ↔
      Equivalent (Scoped.embed (List.finRange 3) a) (Scoped.embed (List.finRange 3) b) :=
  Scoped.check_correct a b

#eval show IO Unit from do
  unless Scoped.check saved expected && !Scoped.check saved different do
    throw (IO.userError "Scoped save example")

end ScopedSaveExample
