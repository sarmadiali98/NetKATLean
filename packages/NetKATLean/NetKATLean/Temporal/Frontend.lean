import NetKATLean.Temporal.IndexedUniform

/-! Collect temporal guards automatically from a source policy. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT

variable {α G H : Type}

def leftIndex (fs gs : List (Formula α)) : Index fs → Index (fs ++ gs) :=
  match fs with
  | [] => fun i => Empty.elim i
  | _ :: rest => fun
    | none => none
    | some i => some (leftIndex rest gs i)

def rightIndex (fs gs : List (Formula α)) : Index gs → Index (fs ++ gs) :=
  match fs with
  | [] => fun i => i
  | _ :: rest => fun i => some (rightIndex rest gs i)

theorem indexed_left (fs gs : List (Formula α)) (i : Index fs) :
    indexed (fs ++ gs) (leftIndex fs gs i) = indexed fs i := by
  induction fs with
  | nil => exact Empty.elim i
  | cons f fs ih =>
    cases i with
    | none => rfl
    | some i => exact ih i

theorem indexed_right (fs gs : List (Formula α)) (i : Index gs) :
    indexed (fs ++ gs) (rightIndex fs gs i) = indexed gs i := by
  induction fs with
  | nil => rfl
  | cons f fs ih => exact ih

def mapGuards (f : G → H) : IndexedPolicy α G → IndexedPolicy α H
  | .guard g => .guard (f g)
  | .update g => .update g
  | .union p q => .union (mapGuards f p) (mapGuards f q)
  | .seq p q => .seq (mapGuards f p) (mapGuards f q)
  | .star p => .star (mapGuards f p)

theorem source_mapGuards (f : G → H) (m : H → Formula α)
    (p : IndexedPolicy α G) :
    indexedSource m (mapGuards f p) = indexedSource (m ∘ f) p := by
  induction p <;> simp_all [mapGuards, indexedSource, Function.comp_def]

def guards : Policy α → List (Formula α)
  | .test a => [a]
  | .update _ => []
  | .union p q | .seq p q => guards p ++ guards q
  | .star p => guards p

def number : (p : Policy α) → IndexedPolicy α (Index (guards p))
  | .test _ => .guard none
  | .update f => .update f
  | .union p q => .union
      (mapGuards (leftIndex (guards p) (guards q)) (number p))
      (mapGuards (rightIndex (guards p) (guards q)) (number q))
  | .seq p q => .seq
      (mapGuards (leftIndex (guards p) (guards q)) (number p))
      (mapGuards (rightIndex (guards p) (guards q)) (number q))
  | .star p => .star (number p)

theorem number_correct (p : Policy α) :
    indexedSource (indexed (guards p)) (number p) = p := by
  induction p with
  | test a => rfl
  | update f => rfl
  | union p q ip iq | seq p q ip iq =>
    simp only [number, guards, indexedSource]
    rw [source_mapGuards, source_mapGuards]
    have l : indexed (guards p ++ guards q) ∘ leftIndex (guards p) (guards q) =
        indexed (guards p) := funext (indexed_left _ _)
    have r : indexed (guards p ++ guards q) ∘ rightIndex (guards p) (guards q) =
        indexed (guards q) := funext (indexed_right _ _)
    rw [l, r, ip, iq]
  | star p ih => exact congrArg Policy.star ih

def temporalCheckAt {d n : Nat} (p : Policy (FieldDD.Pkt d n))
    (x : FieldDD.Pkt d n) : Bool :=
  bundledCheckAt (guards p) (number p) x

theorem temporalCheckAt_correct {d n : Nat} (p : Policy (FieldDD.Pkt d n))
    (x : FieldDD.Pkt d n) :
    temporalCheckAt p x = true ↔ ∀ k : History (FieldDD.Pkt d n), ¬ Rel p [x] k.toList := by
  rw [temporalCheckAt, bundledCheckAt_correct]
  simp only [indexedSafeAt, indexedRel, number_correct]
  rfl

end TemporalNetKAT
