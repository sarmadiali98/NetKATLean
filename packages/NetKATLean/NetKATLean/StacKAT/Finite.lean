import NetKATLean.StacKAT.Semantics

/-! Executable evaluation of the star-free StacKAT fragment.
The stack remains unbounded. Star is deliberately excluded by the theorem.
-/
namespace StacKAT

variable {F V : Type} [DecidableEq F] [DecidableEq V]

def starFree : Expr F V → Bool
  | .union a b | .seq a b => starFree a && starFree b
  | .star _ => false
  | _ => true

def run : Expr F V → Packet F V → List (Packet F V)
  | .zero, _ => []
  | .one, p => [p]
  | .union a b, p => run a p ++ run b p
  | .seq a b, p => (run a p).flatMap (run b)
  | .star _, _ => []
  | .test f v, p => if p.1 f = v then [p] else []
  | .assign f v, p => [(Function.update p.1 f v, p.2)]
  | .push v, p => [(p.1, v :: p.2)]
  | .pop v, p => match p.2 with
    | [] => []
    | w :: s => if w = v then [(p.1, s)] else []

theorem run_correct (a : Expr F V) (h : starFree a = true)
    (p q : Packet F V) : q ∈ run a p ↔ denote a p q := by
  induction a generalizing p q with
  | zero => simp [run, denote]
  | one => simp [run, denote, eq_comm]
  | union a b ia ib =>
    have ha : starFree a = true := (Bool.and_eq_true _ _).mp h |>.1
    have hb : starFree b = true := (Bool.and_eq_true _ _).mp h |>.2
    simp only [run, List.mem_append, denote, ia ha, ib hb]
  | seq a b ia ib =>
    have ha : starFree a = true := (Bool.and_eq_true _ _).mp h |>.1
    have hb : starFree b = true := (Bool.and_eq_true _ _).mp h |>.2
    simp only [run, List.mem_flatMap, denote, ia ha, ib hb]
  | star a ih => simp [starFree] at h
  | test f v => by_cases hv : p.1 f = v <;> simp [run, denote, hv, eq_comm]
  | assign f v => simp [run, denote, eq_comm]
  | push v => simp [run, denote, eq_comm]
  | pop v =>
    rcases p with ⟨h, s⟩
    rcases q with ⟨g, t⟩
    cases s with
    | nil => simp [run, denote]
    | cons w s =>
      by_cases hw : w = v
      · subst w
        simp [run, denote, eq_comm, and_comm]
      · simp [run, denote, hw]

end StacKAT
