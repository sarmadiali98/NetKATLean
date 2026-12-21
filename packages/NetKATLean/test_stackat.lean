import NetKATLean.StacKAT

open StacKAT

private abbrev E := Expr (Fin 2) (Fin 3)
private abbrev P := Packet (Fin 2) (Fin 3)
private def pkt : P := (fun _ => 0, [1, 2])
private def observe (p : P) := (List.ofFn p.1, p.2)

-- Push and matching pop leave the complete packet unchanged.
example : (run (.seq (.push 2) (.pop 2) : E) pkt).map observe = [observe pkt] := by decide

-- A mismatching or empty stack rejects.
example : (run (.pop 0 : E) pkt).map observe = [] := by decide
example : (run (.pop 1 : E) (pkt.1, [])).map observe = [] := by decide

-- Field writes and stack operations interact through the packet state.
example : (run (.seq (.assign 0 2) (.test 0 2) : E) pkt).map observe =
    [([2, 0], pkt.2)] := by decide

example (p q : P) :
    q ∈ run (.union (.push 0) (.pop 1) : E) p ↔
      denote (.union (.push 0) (.pop 1) : E) p q :=
  run_correct _ (by rfl) p q

example (p : P) : denote (.star (.push 0) : E) p p :=
  Relation.ReflTransGen.refl

example : Equivalent (Expr.seq (.push (1 : Fin 3)) (.pop 1) : E) .one :=
  push_pop _

example : Equivalent (Expr.seq (.push (1 : Fin 3)) (.pop 2) : E) .zero :=
  push_pop_different (by decide)

private abbrev L := Local (Fin 2) (Fin 3)

example (a b : L) :
    Local.check a b = true ↔ Equivalent a.embed b.embed :=
  Local.check_correct a b

example (x y : Fin 2 → Fin 3) (s t : List (Fin 3)) :
    denote (Local.embed (.star (.assign 0 1) : L)) (x,s) (y,t) ↔
      DyNetKAT.NetKAT.Semantics (Local.toNet (.star (.assign 0 1) : L)) x y ∧ s = t :=
  Local.toNet_correct _ _ _ _ _

example (p q : P) :
    denote (pushField (List.finRange 3) 0) p q ↔ q = (p.1, p.1 0 :: p.2) :=
  pushField_correct _ (by intro v; simp) _ _ _

example (p q : P) :
    denote (popField (List.finRange 3) 1) p q ↔
      ∃ v s, p.2 = v :: s ∧ q = (Function.update p.1 1 v, s) :=
  popField_correct _ (by intro v; simp) _ _ _

-- The KATch adapter's finite guard preserves stack-free equivalence.
example (a b : StacKAT.Local (Fin 1) (Fin 3)) :
    StacKAT.Local.check a b = true ↔
      StacKAT.Equivalent (StacKAT.Local.guardedInt a).embed
        (StacKAT.Local.guardedInt b).embed :=
  StacKAT.Local.guardedInt_check_correct a b

#print axioms StacKAT.Local.guardedInt_check_correct

private abbrev S := StacKAT.Scoped (Fin 2) (Fin 3)

-- Exercise the executable checker without adding a proof axiom.
#eval show IO Unit from do
  let restored := StacKAT.Scoped.check
    (.save 0 (.base (.assign 0 2)) : S) (.base .one)
  let retained := StacKAT.Scoped.check
    (.save 0 (.base (.assign 1 2)) : S) (.base (.assign 1 2))
  let different := StacKAT.Scoped.check
    (.save 0 (.base (.assign 1 2)) : S) (.base .one)
  unless restored && retained && !different do
    throw (IO.userError "Scoped save regression")

example (a b : S) :
    StacKAT.Scoped.check a b = true ↔
      Equivalent (StacKAT.Scoped.embed (List.finRange 3) a)
        (StacKAT.Scoped.embed (List.finRange 3) b) :=
  StacKAT.Scoped.check_correct a b

#print axioms StacKAT.Scoped.check_correct
