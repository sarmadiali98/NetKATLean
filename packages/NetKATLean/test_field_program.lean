import NetKATLean.Core.FieldProgram

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.SPP
open DyNetKAT.NetKAT.SPP.FieldProgram

private def flipProgram : Program 2 :=
  .union (.seq (.test 0) (.assign 1)) (.seq (.test 1) (.assign 0))

example : relation flipProgram 0 1 = true := by decide
example : relation flipProgram 1 0 = true := by decide
example : relation flipProgram 0 0 = false := by decide

example (f : Fin 3) (x y : FieldDD.Pkt 3 2) :
    Semantics (emit f flipProgram) x y ↔ fieldSpec f (relation flipProgram) x y :=
  emit_correct f flipProgram x y

example (f : Fin 3) :
    M 2 (Cert (Semantics (emit f flipProgram))) := FieldProgram.compile f flipProgram
