import NetKATLean.Core.SPP

/-! Experimental composition for diagrams whose first field has one output
per input. This avoids joining unrelated intermediate columns. -/
namespace DyNetKAT.NetKAT.SPP

private def scaleRow (u : D n k) (row : Row n k)
    (prod : (a b : D n k) → M n (Cert (op true (eval k a) (eval k b)))) :
    M n {r : Row n k // ∀ j x y, eval k (get j r) x y ↔
      ∃ z, eval k u x z ∧ eval k (get j row) z y} := do
  match row with
  | .nil => return ⟨.nil,by simp [get]⟩
  | .cons i t rest =>
    let a ← prod u t
    let b ← scaleRow u rest prod
    return ⟨.cons i a.val b.val,by
      intro j x y
      by_cases h : j = i
      · subst j
        simp only [get, ↓reduceIte, a.property, op]
      · simpa only [get, if_neg h] using b.property j x y⟩

/-- Compose using a certified singleton first-field row for every input. -/
def singletonProduct (a b : D n (k+1)) (target : Fin n → Fin n)
    (tail : Fin n → D n k)
    (single : ∀ i, view a i = .cons (target i) (tail i) .nil)
    (prod : (a b : D n k) → M n (Cert (op true (eval k a) (eval k b)))) :
    M n (Cert (op true (eval (k+1) a) (eval (k+1) b))) := do
  buildRows (op true (eval (k+1) a) (eval (k+1) b)) (fun i => i)
    (by intro i j h; change i = j at h; subst j; intros; rfl)
    (fun i => do
      let t ← scaleRow (tail i) (view b (target i)) prod
      return ⟨t.val,by
        intro j x y
        rw [t.property]
        simp only [op, ↓reduceIte, eval, Fin.cons_zero, Fin.tail_cons,
          single i, get]
        constructor
        · rintro ⟨z,hl,hr⟩
          exact ⟨Fin.cons (target i) z,by simpa [eval,single,get] using hl,
            by simpa [eval] using hr⟩
        · rintro ⟨z,hl,hr⟩
          by_cases h : z 0 = target i
          · exact ⟨Fin.tail z,by simpa [eval,single,get,h] using hl,
              by simpa [eval,h] using hr⟩
          · simp [eval,single,get,h] at hl⟩)

private def singleRow : Row n k → Option (Fin n × D n k)
  | .cons i t .nil => some (i,t)
  | _ => none

private theorem singleRow_sound (r : Row n k) (h : (singleRow r).isSome) :
    r = .cons ((singleRow r).get h).1 ((singleRow r).get h).2 .nil := by
  cases r with
  | nil => simp [singleRow] at h
  | cons i t rest =>
    cases rest with
    | nil => rfl
    | cons j u rest => simp [singleRow] at h

/-- Try the singleton-row specialization. A failed recognition leaves the
caller free to use the general product. -/
def trySingletonProduct (a b : D n (k+1))
    (prod : (a b : D n k) → M n (Cert (op true (eval k a) (eval k b)))) :
    Option (M n (Cert (op true (eval (k+1) a) (eval (k+1) b)))) :=
  if h : ∀ i, (singleRow (view a i)).isSome then
    let entry := fun i => (singleRow (view a i)).get (h i)
    some (singletonProduct a b (fun i => (entry i).1) (fun i => (entry i).2)
      (fun i => singleRow_sound (view a i) (h i)) prod)
  else none

end DyNetKAT.NetKAT.SPP
