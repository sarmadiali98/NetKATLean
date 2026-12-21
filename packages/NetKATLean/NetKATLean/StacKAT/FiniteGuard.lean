import NetKATLean.StacKAT.ValueMap

/-! Finite-domain guards for the single-field KATch comparison adapter. -/
namespace StacKAT.Local

def intValue (i : Fin 3) : Int := i.val

theorem intValue_injective : Function.Injective intValue := by
  intro a b h
  apply Fin.ext
  exact Int.ofNat.inj h

def valueGuard : Local (Fin 1) Int :=
  .union (.test 0 0) (.union (.test 0 1) (.test 0 2))

def guardedInt (a : Local (Fin 1) (Fin 3)) : Local (Fin 1) Int :=
  .seq valueGuard (mapValues intValue a)

theorem valueGuard_out (p q : Packet (Fin 1) Int) :
    denote valueGuard.embed p q ↔ (0 ≤ p.1 0 ∧ p.1 0 < 3) ∧ p = q := by
  change ((p.1 0 = 0 ∧ p = q) ∨ (p.1 0 = 1 ∧ p = q) ∨
    (p.1 0 = 2 ∧ p = q)) ↔ _
  by_cases h : p = q
  · subst q
    simp
    omega
  · simp [h]

theorem guardedInt_map_out (a : Local (Fin 1) (Fin 3))
    (p : Packet (Fin 1) (Fin 3)) (q : Packet (Fin 1) Int) :
    denote (guardedInt a).embed (mapPacket intValue p) q ↔
      ∃ r, denote a.embed p r ∧ mapPacket intValue r = q := by
  change (∃ m, denote valueGuard.embed (mapPacket intValue p) m ∧
    denote (mapValues intValue a).embed m q) ↔ _
  simp only [valueGuard_out]
  have hp : 0 ≤ (mapPacket intValue p).1 0 ∧ (mapPacket intValue p).1 0 < 3 := by
    change 0 ≤ ((p.1 0).val : Int) ∧ ((p.1 0).val : Int) < 3
    omega
  simp only [hp, true_and]
  rw [← mapValues_out a intValue intValue_injective]
  simp

theorem guardedInt_equivalent (a b : Local (Fin 1) (Fin 3)) :
    Equivalent (guardedInt a).embed (guardedInt b).embed ↔ Equivalent a.embed b.embed := by
  constructor
  · intro h p q
    have e := h (mapPacket intValue p) (mapPacket intValue q)
    rw [guardedInt_map_out, guardedInt_map_out] at e
    have inj : Function.Injective (mapPacket (F := Fin 1) intValue) :=
      mapPacket_injective intValue_injective
    constructor
    · intro hp
      obtain ⟨r, hr, he⟩ := e.mp ⟨q, hp, rfl⟩
      exact (inj he) ▸ hr
    · intro hp
      obtain ⟨r, hr, he⟩ := e.mpr ⟨q, hp, rfl⟩
      exact (inj he) ▸ hr
  · intro h p q
    obtain ⟨x,s⟩ := p
    obtain ⟨y,t⟩ := q
    rw [stack_frame (guardedInt a) x y s t, stack_frame (guardedInt b) x y s t]
    by_cases hx : 0 ≤ x 0 ∧ x 0 < 3
    · let u : Fin 1 → Fin 3 := fun _ => ⟨(x 0).toNat, by omega⟩
      have hu : intValue ∘ u = x := by
        funext i
        have hi : i = 0 := Subsingleton.elim _ _
        subst i
        change (((x 0).toNat : Nat) : Int) = x 0
        omega
      have he : (x, ([] : List Int)) = mapPacket intValue (u, []) := by
        exact Prod.ext hu.symm rfl
      rw [he, guardedInt_map_out, guardedInt_map_out]
      simp only [h (u, [])]
    · have no (c : Local (Fin 1) (Fin 3)) :
          ¬ denote (guardedInt c).embed (x,[]) (y,[]) := by
        rintro ⟨m, hm, _⟩
        exact hx ((valueGuard_out _ _).mp hm).1
      exact iff_of_false (fun z => no a z.1) (fun z => no b z.1)

theorem guardedInt_check_correct (a b : Local (Fin 1) (Fin 3)) :
    check a b = true ↔ Equivalent (guardedInt a).embed (guardedInt b).embed :=
  (check_correct a b).trans (guardedInt_equivalent a b).symm

end StacKAT.Local
