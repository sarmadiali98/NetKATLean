import NetKATLean.StacKAT.Local

/-! Value embeddings for stack-free comparison adapters. -/
namespace StacKAT.Local

variable {F V W : Type} [DecidableEq F]

def mapValues (f : V → W) : Local F V → Local F W
  | .zero => .zero
  | .one => .one
  | .union a b => .union (mapValues f a) (mapValues f b)
  | .seq a b => .seq (mapValues f a) (mapValues f b)
  | .star a => .star (mapValues f a)
  | .test x v => .test x (f v)
  | .assign x v => .assign x (f v)

def mapPacket (f : V → W) (p : Packet F V) : Packet F W :=
  (f ∘ p.1, p.2.map f)

omit [DecidableEq F] in
theorem mapPacket_injective {f : V → W} (hf : Function.Injective f) :
    Function.Injective (mapPacket (F := F) f) := by
  intro p q h
  apply Prod.ext
  · funext i
    exact hf (congrFun (congrArg Prod.fst h) i)
  · exact hf.list_map (congrArg Prod.snd h)

theorem mapPacket_update (f : V → W) (p : Packet F V) (x : F) (v : V) :
    mapPacket f (Function.update p.1 x v, p.2) =
      (Function.update (mapPacket f p).1 x (f v), (mapPacket f p).2) := by
  apply Prod.ext
  · funext i
    by_cases h : i = x
    · subst i
      simp [mapPacket]
    · simp [mapPacket, Function.comp_def, Function.update_of_ne h]
  · rfl

theorem mapValues_out (a : Local F V) (f : V → W) (hf : Function.Injective f)
    (p : Packet F V) (q : Packet F W) :
    denote (mapValues f a).embed (mapPacket f p) q ↔
      ∃ r, denote a.embed p r ∧ mapPacket f r = q := by
  induction a generalizing p q with
  | zero => simp [mapValues, embed, denote]
  | one => simp [mapValues, embed, denote, eq_comm]
  | test x v =>
    change ((f (p.1 x) = f v) ∧ mapPacket f p = q) ↔ _
    simp only [hf.eq_iff, embed, denote]
    constructor
    · rintro ⟨hv, rfl⟩
      exact ⟨p, ⟨hv, rfl⟩, rfl⟩
    · rintro ⟨r, ⟨hv, rfl⟩, he⟩
      exact ⟨hv, he⟩
  | assign x v =>
    change q = (Function.update (mapPacket f p).1 x (f v), (mapPacket f p).2) ↔ _
    rw [← mapPacket_update]
    simp [embed, denote, eq_comm]
  | union a b ia ib =>
    simp only [mapValues, embed, denote, ia, ib]
    constructor
    · rintro (⟨r, hr, he⟩ | ⟨r, hr, he⟩)
      · exact ⟨r, Or.inl hr, he⟩
      · exact ⟨r, Or.inr hr, he⟩
    · rintro ⟨r, hr | hr, he⟩
      · exact Or.inl ⟨r, hr, he⟩
      · exact Or.inr ⟨r, hr, he⟩
  | seq a b ia ib =>
    change (∃ m, denote (mapValues f a).embed (mapPacket f p) m ∧
      denote (mapValues f b).embed m q) ↔ _
    constructor
    · rintro ⟨m, ha, hb⟩
      obtain ⟨r, hr, rfl⟩ := (ia _ _).mp ha
      obtain ⟨s, hs, he⟩ := (ib _ _).mp hb
      exact ⟨s, ⟨r, hr, hs⟩, he⟩
    · rintro ⟨s, ⟨r, hr, hs⟩, he⟩
      exact ⟨mapPacket f r, (ia _ _).mpr ⟨r, hr, rfl⟩, (ib _ _).mpr ⟨s, hs, he⟩⟩
  | star a ia =>
    change Relation.ReflTransGen (denote (mapValues f a).embed) (mapPacket f p) q ↔ _
    constructor
    · intro h
      have lift : ∀ {u v}, Relation.ReflTransGen (denote (mapValues f a).embed) u v →
          ∀ r, mapPacket f r = u → ∃ s,
            Relation.ReflTransGen (denote a.embed) r s ∧ mapPacket f s = v := by
        intro u v h
        induction h with
        | refl => exact fun r he => ⟨r, .refl, he⟩
        | @tail v w huv hvw ih =>
          intro r he
          obtain ⟨s, hs, rfl⟩ := ih r he
          obtain ⟨t, ht, he⟩ := (ia _ _).mp hvw
          exact ⟨t, hs.tail ht, he⟩
      exact lift h p rfl
    · rintro ⟨r, hr, rfl⟩
      exact Relation.ReflTransGen.lift (mapPacket f)
        (fun u v h => (ia _ _).mpr ⟨v, h, rfl⟩) hr

/-- Stack-free expressions preserve the stack and ignore its contents. -/
theorem stack_frame (a : Local F V) (x y : F → V) (s t : List V) :
    denote a.embed (x,s) (y,t) ↔ denote a.embed (x,[]) (y,[]) ∧ s = t := by
  induction a generalizing x y s t with
  | zero => simp [embed, denote]
  | one => simp [embed, denote, Prod.mk.injEq]
  | test f v => simp [embed, denote, Prod.mk.injEq]; tauto
  | assign f v => simp [embed, denote, Prod.mk.injEq, eq_comm]
  | union a b ia ib =>
    simp only [embed, denote] at *
    rw [ia, ib]
    tauto
  | seq a b ia ib =>
    change (∃ p : Packet F V, denote a.embed (x,s) p ∧ denote b.embed p (y,t)) ↔ _
    constructor
    · rintro ⟨⟨z,u⟩, ha, hb⟩
      obtain ⟨ha0, eq⟩ := (ia x z s u).mp ha
      subst u
      obtain ⟨hb, ht⟩ := (ib z y s t).mp hb
      exact ⟨⟨(z,[]), ha0, hb⟩, ht⟩
    · rintro ⟨⟨⟨z,u⟩, ha, hb⟩, rfl⟩
      obtain ⟨ha, hu⟩ := (ia x z [] u).mp ha
      obtain ⟨hb, _⟩ := (ib z y u []).mp hb
      subst u
      exact ⟨(z,s), (ia x z s s).mpr ⟨ha,rfl⟩, (ib z y s s).mpr ⟨hb,rfl⟩⟩
  | star a ia =>
    change Relation.ReflTransGen (denote a.embed) (x,s) (y,t) ↔ _
    constructor
    · intro h
      have strip : ∀ {p q : Packet F V}, Relation.ReflTransGen (denote a.embed) p q →
          Relation.ReflTransGen (denote a.embed) (p.1,[]) (q.1,[]) ∧ p.2 = q.2 := by
        intro p q hp
        induction hp with
        | refl => exact ⟨.refl, rfl⟩
        | @tail p q hp hq ih =>
          obtain ⟨step, eq⟩ := (ia ..).mp hq
          exact ⟨ih.1.tail step, ih.2.trans eq⟩
      exact strip h
    · rintro ⟨h, rfl⟩
      exact Relation.ReflTransGen.lift (fun p : Packet F V => (p.1,s))
        (fun p q hp => (ia ..).mpr ⟨((ia ..).mp hp).1, rfl⟩) h

theorem mapValues_equivalent (a b : Local F V) (f : V → W) (hf : Function.Injective f)
    (h : Equivalent a.embed b.embed) (p : Packet F V) (q : Packet F W) :
    denote (mapValues f a).embed (mapPacket f p) q ↔
      denote (mapValues f b).embed (mapPacket f p) q := by
  rw [mapValues_out _ _ hf, mapValues_out _ _ hf]
  simp only [h p]

end StacKAT.Local
