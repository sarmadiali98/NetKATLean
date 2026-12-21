import DyNetKATLean.PacketPrefixCheck

open DyNetKAT DyNetKAT.NetKAT
open DyNetKAT.DyNetKAT

private abbrev S := FieldDD.schema 1 3
private abbrev P := SPP.Policy 1 3

example (env : RecEnv S) (p q : P) (continuation : DyNetKAT S) :
    PacketPrefixCheck.check p q = true ↔
      Bisimilar env (.nSeq p continuation) (.nSeq q continuation) :=
  PacketPrefixCheck.check_correct env p q continuation

private def write0 : P := .assign1 (⟨0, by decide⟩ : Fin 1) (⟨0, by decide⟩ : Fin 3)
private def write1 : P := .assign1 (⟨0, by decide⟩ : Fin 1) (⟨1, by decide⟩ : Fin 3)

#eval show IO Unit from do
  unless PacketPrefixCheck.check (.seq write0 write1) write1 &&
      !PacketPrefixCheck.check write0 write1 do
    throw (IO.userError "Packet prefix regression")

#print axioms PacketPrefixCheck.check_correct
