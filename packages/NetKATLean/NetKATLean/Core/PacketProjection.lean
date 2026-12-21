import NetKATLean.Core.SPP

/-! Experimental direct projection of an SPP relation to its input guard.
This module is opt-in. It does not change the benchmark checker.
-/
namespace DyNetKAT.NetKAT.SPP
open FieldDD (Pkt)

private abbrev domainGuard {k n : Nat} (r : R k n) : R k n :=
  fun x y => x = y ∧ ∃ z, r x z

private def collectDomain (js : List (Fin n)) (f : Fin n → D n k)
    (project : ∀ j, M n (Cert (domainGuard (eval k (f j))))) :
    M n (Cert (fun x y => x = y ∧ ∃ j ∈ js, ∃ z, eval k (f j) x z)) := do
  match js with
  | [] =>
    return ⟨zero k,by funext x y; simp⟩
  | j :: rest =>
    let a ← project j
    let b ← collectDomain rest f project
    let t ← plus k a.val b.val
    return ⟨t.val,by
      rw [t.property, a.property, b.property]
      funext x y
      apply propext
      simp only [op, Bool.false_eq_true, ↓reduceIte, domainGuard,
        List.mem_cons, exists_eq_or_imp]
      aesop⟩

/-- Project a relation onto its input and encode the result as an identity
relation restricted to the input domain. Each row is projected recursively. -/
def projectDomain : (k : Nat) → (a : D n k) → M n (Cert (domainGuard (eval k a)))
  | 0, .leaf b => pure ⟨.leaf b,by
      funext x y
      have e : x = y := Subsingleton.elim _ _
      subst y
      simp [domainGuard, eval]⟩
  | k+1, a => do
    buildRows (domainGuard (eval (k+1) a)) (fun i => i)
      (by intro i j h; change i = j at h; subst j; intros; rfl) (fun i => do
        let t ← collectDomain (List.finRange n) (fun j => get j (view a i))
          (fun j => projectDomain k (get j (view a i)))
        return ⟨.cons i t.val .nil,by
          intro j x y
          by_cases h : j = i
          · subst j
            simp only [get, ↓reduceIte, t.property]
            constructor
            · rintro ⟨rfl, u, hu, z, hz⟩
              exact ⟨rfl, Fin.cons u z, by simpa [eval] using hz⟩
            · rintro ⟨e,z,hz⟩
              have hy : x = y := congrArg Fin.tail e
              subst y
              exact ⟨rfl,z 0,List.mem_finRange _,Fin.tail z,by simpa [eval] using hz⟩
          · simp only [get, if_neg h, eval_zero, false_iff]
            rintro ⟨e, _⟩
            exact h (congrArg (fun p : Pkt (k+1) n => p 0) e).symm⟩)

private def collectRange (is : List (Fin n)) (f : Fin n → D n k)
    (project : ∀ i, M n (Cert (fun _ y => ∃ x, eval k (f i) x y))) :
    M n (Cert (fun _ y => ∃ i ∈ is, ∃ x, eval k (f i) x y)) := do
  match is with
  | [] => return ⟨zero k,by funext x y; simp⟩
  | i :: rest =>
    let a ← project i
    let b ← collectRange rest f project
    let t ← plus k a.val b.val
    return ⟨t.val,by
      rw [t.property, a.property, b.property]
      funext x y
      apply propext
      simp only [op, Bool.false_eq_true, ↓reduceIte, List.mem_cons,
        exists_eq_or_imp]
    ⟩

/-- Project a relation onto its output, encoded independently of the input.
Unlike general composition this traverses each input/output branch directly. -/
def projectRange : (k : Nat) → (a : D n k) →
    M n (Cert (fun _ y => ∃ x, eval k a x y))
  | 0, .leaf b => pure ⟨.leaf b,by
      funext x y
      simp [eval]⟩
  | k+1, a => do
    buildRows (fun _ y => ∃ x, eval (k+1) a x y) (fun _ => ())
      (by intros; rfl) (fun _ => do
        let row ← sparse (fun j _ y => ∃ x, eval (k+1) a x (Fin.cons j y))
          (fun j => do
            let t ← collectRange (List.finRange n) (fun i => get j (view a i))
              (fun i => projectRange k (get j (view a i)))
            return ⟨t.val,by
              rw [t.property]
              funext x y
              apply propext
              constructor
              · rintro ⟨i,_,z,h⟩
                exact ⟨Fin.cons i z,by simpa [eval] using h⟩
              · rintro ⟨z,h⟩
                exact ⟨z 0,List.mem_finRange _,Fin.tail z,by simpa [eval] using h⟩⟩)
          (List.finRange n)
        return ⟨row.val,by
          intro j x y
          rw [row.property]
          simp⟩)

private def unionSets (is : List (Fin n)) (f : Fin n → Pkt k n → Prop)
    (build : ∀ i, M n (Cert (fun _ y => f i y))) :
    M n (Cert (fun _ y => ∃ i ∈ is, f i y)) := do
  match is with
  | [] => return ⟨zero k,by funext x y; simp⟩
  | i :: rest =>
    let a ← build i
    let b ← unionSets rest f build
    let t ← plus k a.val b.val
    return ⟨t.val,by
      rw [t.property,a.property,b.property]
      funext x y
      apply propext
      simp only [op, Bool.false_eq_true, ↓reduceIte, List.mem_cons,
        exists_eq_or_imp]⟩

/-- Compute a packet image by restricting each input branch before descending.
The set diagram must be independent of its first packet argument. -/
def projectImage : (k : Nat) → (a b : D n k) → (s : Pkt k n → Prop) →
    (∀ x y, eval k a x y ↔ s y) →
    M n (Cert (fun _ y => ∃ x, s x ∧ eval k b x y))
  | 0, .leaf c, .leaf b, s, ha => pure ⟨.leaf (c && b),by
      funext x y
      apply propext
      simp only [eval, Bool.and_eq_true]
      constructor
      · rintro ⟨hc,hb⟩
        exact ⟨y,(ha y y).mp hc,hb⟩
      · rintro ⟨z,hz,hb⟩
        exact ⟨(ha z z).mpr hz,hb⟩⟩
  | k+1, a, b, s, ha => do
    buildRows (fun _ y => ∃ x, s x ∧ eval (k+1) b x y) (fun _ => ())
      (by intros; rfl) (fun _ => do
        let row ← sparse (fun j _ y => ∃ x, s x ∧ eval (k+1) b x (Fin.cons j y))
          (fun j => do
            let f := fun (i : Fin n) (y : Pkt k n) =>
              ∃ x, s (Fin.cons i x) ∧ eval k (get j (view b i)) x y
            let t ← unionSets (List.finRange n) f (fun i => do
              let src := get i (view a i)
              have hs : ∀ x y, eval k src x y ↔ s (Fin.cons i y) := by
                intro x y
                simpa [eval,src] using (ha (Fin.cons i x) (Fin.cons i y))
              let u ← projectImage k src (get j (view b i)) _ hs
              return ⟨u.val,u.property⟩)
            return ⟨t.val,by
              rw [t.property]
              funext x y
              apply propext
              constructor
              · rintro ⟨i,_,z,hz,hr⟩
                exact ⟨Fin.cons i z,hz,by simpa [eval] using hr⟩
              · rintro ⟨z,hz,hr⟩
                exact ⟨z 0,List.mem_finRange _,Fin.tail z,by simpa using hz,by simpa [eval] using hr⟩⟩)
          (List.finRange n)
        return ⟨row.val,by
          intro j x y
          rw [row.property]
          simp⟩)

private def unionGuards (is : List (Fin n)) (f : Fin n → Pkt k n → Prop)
    (build : ∀ i, M n (Cert (fun x y => x = y ∧ f i x))) :
    M n (Cert (fun x y => x = y ∧ ∃ i ∈ is, f i x)) := do
  match is with
  | [] => return ⟨zero k,by funext x y; simp⟩
  | i :: rest =>
    let a ← build i
    let b ← unionGuards rest f build
    let t ← plus k a.val b.val
    return ⟨t.val,by
      rw [t.property,a.property,b.property]
      funext x y
      apply propext
      simp only [op, Bool.false_eq_true, ↓reduceIte, List.mem_cons,
        exists_eq_or_imp]
      aesop⟩

/-- Compute the input guard of a relation restricted to a target packet set. -/
def projectPreimage : (k : Nat) → (a b : D n k) → (s : Pkt k n → Prop) →
    (∀ x y, eval k a x y ↔ s y) →
    M n (Cert (fun x y => x = y ∧ ∃ z, eval k b x z ∧ s z))
  | 0, .leaf c, .leaf b, s, ha => pure ⟨.leaf (b && c),by
      funext x y
      have e : x = y := Subsingleton.elim _ _
      apply propext
      simp only [eval, Bool.and_eq_true]
      constructor
      · rintro ⟨hb,hc⟩
        exact ⟨e, y, hb, (ha y y).mp hc⟩
      · rintro ⟨_,z,hb,hz⟩
        exact ⟨hb,(ha z z).mpr hz⟩⟩
  | k+1, a, b, s, ha => do
    buildRows (fun x y => x = y ∧ ∃ z, eval (k+1) b x z ∧ s z)
      (fun i => i) (by intro i j h; change i = j at h; subst j; intros; rfl)
      (fun i => do
        let f := fun (j : Fin n) (x : Pkt k n) =>
          ∃ z, eval k (get j (view b i)) x z ∧ s (Fin.cons j z)
        let t ← unionGuards (List.finRange n) f (fun j => do
          let target := get j (view a j)
          have hs : ∀ x y, eval k target x y ↔ s (Fin.cons j y) := by
            intro x y
            simpa [eval,target] using (ha (Fin.cons j x) (Fin.cons j y))
          let u ← projectPreimage k target (get j (view b i)) _ hs
          return ⟨u.val,u.property⟩)
        return ⟨.cons i t.val .nil,by
          intro j x y
          by_cases h : j = i
          · subst j
            simp only [get, ↓reduceIte, t.property]
            constructor
            · rintro ⟨rfl,u,_,z,hz,hs⟩
              exact ⟨rfl,Fin.cons u z,by simpa [eval] using hz,hs⟩
            · rintro ⟨e,z,hz,hs⟩
              have hy : x = y := congrArg Fin.tail e
              subst y
              exact ⟨rfl,z 0,List.mem_finRange _,Fin.tail z,
                by simpa [eval] using hz,by simpa using hs⟩
          · simp only [get, if_neg h, eval_zero, false_iff]
            rintro ⟨e, _⟩
            exact h (congrArg (fun p : Pkt (k+1) n => p 0) e).symm⟩)

end DyNetKAT.NetKAT.SPP
