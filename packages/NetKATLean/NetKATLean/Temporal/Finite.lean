import NetKATLean.Temporal.Monitor
import Mathlib.Data.Fintype.Prod

/-! A finite Boolean state for each formula and its subformulas. -/
namespace TemporalNetKAT

variable {α : Type}

private theorem congrTwo {β γ δ : Type} (f : β → γ → δ)
    {a b : β} {c d : γ} (h : a = b) (k : c = d) : f a c = f b d := by
  cases h
  cases k
  rfl

def Memory : Formula α → Type
  | .atom _ => Bool
  | .neg a | .previous a => Bool × Memory a
  | .both a b | .since a b => Bool × Memory a × Memory b

def memoryDecidableEq : (a : Formula α) → DecidableEq (Memory a)
  | .atom _ => inferInstanceAs (DecidableEq Bool)
  | .neg a | .previous a =>
    letI := memoryDecidableEq a
    inferInstanceAs (DecidableEq (Bool × Memory a))
  | .both a b | .since a b =>
    letI := memoryDecidableEq a
    letI := memoryDecidableEq b
    inferInstanceAs (DecidableEq (Bool × Memory a × Memory b))

/-- Each formula has finitely many memory states, independently of history
length. -/
def memoryFintype : (a : Formula α) → Fintype (Memory a)
  | .atom _ => inferInstanceAs (Fintype Bool)
  | .neg a | .previous a =>
    letI := memoryFintype a
    inferInstanceAs (Fintype (Bool × Memory a))
  | .both a b | .since a b =>
    letI := memoryFintype a
    letI := memoryFintype b
    inferInstanceAs (Fintype (Bool × Memory a × Memory b))

def value : (a : Formula α) → Memory a → Bool
  | .atom _, s => s
  | .neg _, s | .previous _, s => s.1
  | .both _ _, s | .since _ _, s => s.1

def initial : (a : Formula α) → Memory a
  | .atom _ => false
  | .neg a | .previous a => (false, initial a)
  | .both a b | .since a b => (false, initial a, initial b)

def tick : (a : Formula α) → Memory a → α → Memory a
  | .atom f, _, x => f x
  | .neg a, s, x =>
    let t := tick a s.2 x
    (!(value a t), t)
  | .previous a, s, x => (value a s.2, tick a s.2 x)
  | .both a b, s, x =>
    let u := tick a s.2.1 x
    let v := tick b s.2.2 x
    (value a u && value b v, u, v)
  | .since a b, s, x =>
    let u := tick a s.2.1 x
    let v := tick b s.2.2 x
    (value b v || (value a u && s.1), u, v)

/-- Agreement at every node with evaluation on the given history. -/
def Represents : (a : Formula α) → Memory a → List α → Prop
  | .atom f, s, h => value (.atom f) s = evaluate h (.atom f)
  | .neg a, s, h =>
    value (.neg a) s = evaluate h (.neg a) ∧ Represents a s.2 h
  | .previous a, s, h =>
    value (.previous a) s = evaluate h (.previous a) ∧ Represents a s.2 h
  | .both a b, s, h =>
    value (.both a b) s = evaluate h (.both a b) ∧
      Represents a s.2.1 h ∧ Represents b s.2.2 h
  | .since a b, s, h =>
    value (.since a b) s = evaluate h (.since a b) ∧
      Represents a s.2.1 h ∧ Represents b s.2.2 h

theorem initial_rep (a : Formula α) : Represents a (initial a) [] := by
  induction a <;> simp_all [Represents, initial, value, evaluate]

theorem rep_value (a : Formula α) (s : Memory a) (h : List α)
    (hs : Represents a s h) : value a s = evaluate h a := by
  cases a <;> first | exact hs | exact hs.1

theorem tick_rep (a : Formula α) (s : Memory a) (h : List α) (x : α)
    (hs : Represents a s h) : Represents a (tick a s x) (x :: h) := by
  induction a with
  | atom f => rfl
  | neg a ih =>
    obtain ⟨hv, ha⟩ := hs
    have ht := ih s.2 ha
    have he := rep_value a _ _ ht
    exact ⟨by simpa [tick, value, evaluate, step] using congrArg Bool.not he, ht⟩
  | previous a ih =>
    obtain ⟨hv, ha⟩ := hs
    exact ⟨by simpa [tick, value, evaluate, step] using rep_value a _ _ ha, ih s.2 ha⟩
  | both a b ia ib =>
    obtain ⟨hv, ha, hb⟩ := hs
    have hu := ia s.2.1 ha
    have hv' := ib s.2.2 hb
    exact ⟨by
      simpa [tick, value, evaluate, step] using
        congrTwo Bool.and (rep_value a _ _ hu) (rep_value b _ _ hv'),
      hu, hv'⟩
  | since a b ia ib =>
    obtain ⟨hv, ha, hb⟩ := hs
    have hu := ia s.2.1 ha
    have hw := ib s.2.2 hb
    have he : s.1 = evaluate h (.since a b) := hv
    have eq := congrTwo (fun u v => v || (u && s.1))
      (rep_value a _ _ hu) (rep_value b _ _ hw)
    exact ⟨by
      simpa [tick, value, evaluate, step, he] using eq,
      hu, hw⟩

def runMemory (a : Formula α) (xs : List α) : Memory a :=
  xs.foldl (tick a) (initial a)

theorem fold_rep (a : Formula α) (xs h : List α) (s : Memory a)
    (hs : Represents a s h) :
    Represents a (xs.foldl (tick a) s) (xs.reverse ++ h) := by
  induction xs generalizing h s with
  | nil => exact hs
  | cons x xs ih =>
    simpa [List.reverse_cons, List.append_assoc] using
      ih (x :: h) (tick a s x) (tick_rep a s h x hs)

theorem runMemory_correct (a : Formula α) (xs : List α) :
    value a (runMemory a xs) = true ↔ Sat a xs.reverse := by
  have hr : Represents a (runMemory a xs) xs.reverse := by
    simpa [runMemory] using fold_rep a xs [] (initial a) (initial_rep a)
  rw [rep_value a _ _ hr, evaluate_correct]

end TemporalNetKAT
