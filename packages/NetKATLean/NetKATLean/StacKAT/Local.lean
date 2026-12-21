import NetKATLean.StacKAT.Semantics
import NetKATLean.Core.SPP

/-! Stack-free StacKAT expressions reduce to NetKAT. The reduction preserves
all stacks, including arbitrary nonempty initial stacks. -/
namespace StacKAT

inductive Local (F V : Type) where
  | zero
  | one
  | union (a b : Local F V)
  | seq (a b : Local F V)
  | star (a : Local F V)
  | test (f : F) (v : V)
  | assign (f : F) (v : V)

def Local.embed : Local F V → Expr F V
  | .zero => .zero
  | .one => .one
  | .union a b => .union a.embed b.embed
  | .seq a b => .seq a.embed b.embed
  | .star a => .star a.embed
  | .test f v => .test f v
  | .assign f v => .assign f v

namespace Local
open DyNetKAT.NetKAT

private abbrev schema (d n : Nat) := FieldDD.schema d n

def toNet : Local (Fin d) (Fin n) → NetKAT (schema d n)
  | .zero => .drop
  | .one => .id
  | .union a b => .union a.toNet b.toNet
  | .seq a b => .seq a.toNet b.toNet
  | .star a => .star a.toNet
  | .test f v => NetKAT.fieldTestFor f v
  | .assign f v => .assign1 f v

private theorem rtc_star {α : Type} (r : α → α → Prop) (x y : α) :
    Relation.ReflTransGen r x y ↔ StarClosure r x y := by
  constructor
  · intro h
    induction h with
    | refl => exact .refl _
    | @tail b c hab hbc ih =>
      have append : ∀ {i j k}, StarClosure r i j → r j k → StarClosure r i k := by
        intro i j k hij
        induction hij with
        | refl => exact fun hjk => .step hjk (.refl _)
        | step h _ ih => exact fun hjk => .step h (ih hjk)
      exact append ih hbc
  · intro h
    induction h with
    | refl => exact .refl
    | step h _ ih => exact ih.head h

theorem toNet_correct (a : Local (Fin d) (Fin n))
    (x y : Fin d → Fin n) (s t : List (Fin n)) :
    denote a.embed (x,s) (y,t) ↔ Semantics a.toNet x y ∧ s = t := by
  induction a generalizing x y s t with
  | zero => simp [embed, toNet, denote, Semantics]
  | one => simp [embed, toNet, denote, Semantics, Prod.mk.injEq]
  | test f v =>
    change (x f = v ∧ (x,s) = (y,t)) ↔ _
    simp [toNet, NetKAT.fieldTestFor, Semantics, Predicate.holds, Predicate.eval,
      FieldDD.schema, PacketSchema.ofFields, Prod.mk.injEq, and_assoc]
  | assign f v =>
    change (y,t) = (Function.update x f v,s) ↔ _
    simp [toNet, Semantics, FieldDD.schema, PacketSchema.ofFields,
      Prod.mk.injEq, eq_comm]
  | union a b ia ib =>
    simp only [embed, toNet, denote, Semantics, ia, ib]
    tauto
  | seq a b ia ib =>
    simp only [embed, toNet, denote, Semantics]
    constructor
    · rintro ⟨⟨z,u⟩, ha, hb⟩
      obtain ⟨ha', he⟩ := (ia x z s u).mp ha
      subst u
      obtain ⟨hb', he'⟩ := (ib z y s t).mp hb
      exact ⟨⟨z,ha',hb'⟩,he'⟩
    · rintro ⟨⟨z,ha,hb⟩,rfl⟩
      exact ⟨(z,s), (ia ..).mpr ⟨ha,rfl⟩, (ib ..).mpr ⟨hb,rfl⟩⟩
  | star a ih =>
    change Relation.ReflTransGen (denote a.embed) (x,s) (y,t) ↔
      StarClosure (Semantics a.toNet) x y ∧ s = t
    constructor
    · intro h
      have lift : ∀ {p q : Packet (Fin d) (Fin n)},
          Relation.ReflTransGen (denote a.embed) p q →
          StarClosure (Semantics a.toNet) p.1 q.1 ∧ p.2 = q.2 := by
        intro p q h
        induction h with
        | refl => exact ⟨.refl _,rfl⟩
        | @tail b c hab hbc ih' =>
          obtain ⟨hab',hs⟩ := ih'
          obtain ⟨hbc',ht⟩ := (ih b.1 c.1 b.2 c.2).mp hbc
          have append : ∀ {i j k}, StarClosure (Semantics a.toNet) i j →
              Semantics a.toNet j k → StarClosure (Semantics a.toNet) i k := by
            intro i j k hij
            induction hij with
            | refl => exact fun hjk => .step hjk (.refl _)
            | step h _ hi => exact fun hjk => .step h (hi hjk)
          exact ⟨append hab' hbc',hs.trans ht⟩
      exact lift h
    · rintro ⟨h,rfl⟩
      have lift : ∀ {i j}, StarClosure (Semantics a.toNet) i j →
          Relation.ReflTransGen (denote a.embed) (i,s) (j,s) := by
        intro i j h
        induction h with
        | refl => exact .refl
        | step h _ ih' => exact ih'.head ((ih ..).mpr ⟨h,rfl⟩)
      exact lift h

def check (a b : Local (Fin d) (Fin n)) : Bool := SPP.check a.toNet b.toNet

theorem check_correct (a b : Local (Fin d) (Fin n)) :
    check a b = true ↔ Equivalent a.embed b.embed := by
  rw [check, SPP.check_correct]
  constructor
  · intro h p q
    obtain ⟨x,s⟩ := p
    obtain ⟨y,t⟩ := q
    rw [toNet_correct, toNet_correct, h x y]
  · intro h x y
    have e := h (x,[]) (y,[])
    simpa only [toNet_correct, and_true] using e

end Local
end StacKAT
