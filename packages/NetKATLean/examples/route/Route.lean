import NetKATLean.Full

/-! A standalone extension with a primitive that writes and records a waypoint. -/
namespace RouteExample

open DyNetKAT.NetKAT DyNetKAT.NetKAT.Full

inductive Route (d n : Nat) where
  | test (field : Fin d) (value : Fin n)
  | write (field : Fin d) (value : Fin n)
  | record (field : Fin d) (value : Fin n)
  | choice (p q : Route d n)
  | seq (p q : Route d n)
  | repeat (p : Route d n)

abbrev Packet (d n : Nat) := FieldDD.Pkt d n

/-- The source records snapshots in execution order. -/
inductive Runs {d n : Nat} : Route d n → Packet d n → List (Packet d n) → Packet d n → Prop where
  | test {f v x} : x f = v → Runs (.test f v) x [] x
  | write (f v x) : Runs (.write f v) x [] (Function.update x f v)
  | record (f v x) : Runs (.record f v) x [Function.update x f v] (Function.update x f v)
  | left {p q x s y} : Runs p x s y → Runs (.choice p q) x s y
  | right {p q x s y} : Runs q x s y → Runs (.choice p q) x s y
  | seq {p q x s y t z} : Runs p x s y → Runs q y t z → Runs (.seq p q) x (s ++ t) z
  | repeatZero (p x) : Runs (.repeat p) x [] x
  | repeatStep {p x s y t z} :
      Runs (.repeat p) x s y → Runs p y t z → Runs (.repeat p) x (s ++ t) z

def compile {d n : Nat} : Route d n → SPPProgram d n
  | .test f v => fieldTest f v
  | .write f v => .assign1 f v
  | .record f v => .seq (.assign1 f v) .dup
  | .choice p q => .union (compile p) (compile q)
  | .seq p q => .seq (compile p) (compile q)
  | .repeat p => .star (compile p)

theorem runs_sound {d n : Nat} {p : Route d n} {x s y} (h : Runs p x s y) :
    Emits (compile p) x s y := by
  induction h with
  | test h =>
      apply Emits.test
      simpa [fieldTest, Predicate.eval] using h
  | write => exact .assign _ _ _
  | record => exact .seq (.assign _ _ _) (.dup _)
  | left _ ih => exact .left ih
  | right _ ih => exact .right ih
  | seq _ _ ih iq => exact .seq ih iq
  | repeatZero => exact .starZero _ _
  | repeatStep _ _ ih iq => exact .starStep ih iq

theorem runs_complete {d n : Nat} (p : Route d n) {x s y}
    (h : Emits (compile p) x s y) : Runs p x s y := by
  induction p generalizing x s y with
  | test f v =>
      change Emits (fieldTest f v) x s y at h
      cases h with
      | test h =>
          apply Runs.test
          simpa [fieldTest, Predicate.eval] using h
  | write f v =>
      change Emits (.assign1 f v) x s y at h
      cases h
      exact .write _ _ _
  | record f v =>
      change Emits (.seq (.assign1 f v) .dup) x s y at h
      cases h with
      | seq ha hb =>
          cases ha
          cases hb
          exact .record _ _ _
  | choice p q ip iq =>
      change Emits (.union (compile p) (compile q)) x s y at h
      cases h with
      | left h => exact .left (ip h)
      | right h => exact .right (iq h)
  | seq p q ip iq =>
      change Emits (.seq (compile p) (compile q)) x s y at h
      cases h with
      | seq hp hq => exact .seq (ip hp) (iq hq)
  | «repeat» p ip =>
      change Emits (.star (compile p)) x s y at h
      have lift : ∀ {r t b}, Emits (.star (compile p)) r t b → Runs (.repeat p) r t b := by
        intro r t b hr
        generalize he : (Program.star (compile p)) = prog at hr
        induction hr with
        | starZero => cases he; exact .repeatZero _ _
        | starStep hs ht ih it =>
            cases he
            exact .repeatStep (ih rfl) (ip ht)
        | _ => cases he
      exact lift h

theorem compile_correct {d n : Nat} (p : Route d n) (x s y) :
    Emits (compile p) x s y ↔ Runs p x s y :=
  ⟨runs_complete p, runs_sound⟩

/-- The existing checker decides equality of all source traces. -/
theorem checker_correct {d n : Nat} (p q : Route d n) :
    regionCheck (compile p) (compile q) = true ↔
      ∀ x snapshots y, Runs p x snapshots y ↔ Runs q x snapshots y := by
  rw [regionCheck_correct, denote_eq_iff_emits]
  simp only [compile_correct]
  rfl

def via : Route 1 2 := .seq (.record 0 0) (.write 0 1)
def bypass : Route 1 2 := .seq (.record 0 1) (.write 0 1)

-- Both routes finish at value 1, but they record different snapshots.
#guard regionCheck (compile via) (compile via)
#guard !regionCheck (compile via) (compile bypass)

theorem routes_differ :
    ¬ (∀ x snapshots y, Runs via x snapshots y ↔ Runs bypass x snapshots y) := by
  intro h
  let x : Packet 1 2 := fun _ => 0
  let a := Function.update x (0 : Fin 1) (0 : Fin 2)
  let y := Function.update a (0 : Fin 1) (1 : Fin 2)
  have good : Runs via x [a] y :=
    .seq (.record _ _ _) (.write _ _ _)
  have onlySnapshot : ∀ {s y}, Runs bypass x s y →
      s = [Function.update x (0 : Fin 1) (1 : Fin 2)] := by
    intro s y hrun
    change Runs (.seq (.record 0 1) (.write 0 1)) x s y at hrun
    cases hrun with
    | seq hr hw =>
        cases hr
        cases hw
        rfl
  have eq := onlySnapshot ((h x [a] y).mp good)
  have atField := congrFun (List.cons.inj eq).1 (0 : Fin 1)
  simp [a, Function.update_self] at atField

#print axioms checker_correct
#print axioms routes_differ

-- Repeating a silent write preserves the recorded trace.
def direct : Route 1 2 := .seq (.record 0 0) (.write 0 1)
def repeated : Route 1 2 := .seq (.record 0 0) (.seq (.write 0 1) (.write 0 1))

#guard regionCheck (compile direct) (compile repeated)

theorem runs_write {d n : Nat} (f : Fin d) (v : Fin n)
    (x : Packet d n) (s : List (Packet d n)) (y : Packet d n) :
    Runs (.write f v) x s y ↔ s = [] ∧ y = Function.update x f v := by
  constructor
  · intro h
    cases h
    exact ⟨rfl, rfl⟩
  · rintro ⟨rfl, rfl⟩
    exact .write _ _ _

theorem runs_seq {d n : Nat} (p q : Route d n) (x : Packet d n)
    (s : List (Packet d n)) (y : Packet d n) :
    Runs (.seq p q) x s y ↔ ∃ a z b, Runs p x a z ∧ Runs q z b y ∧ s = a ++ b := by
  constructor
  · intro h
    cases h with
    | seq hp hq => exact ⟨_, _, _, hp, hq, rfl⟩
  · rintro ⟨a, z, b, hp, hq, rfl⟩
    exact .seq hp hq

theorem direct_equivalent :
    ∀ x snapshots y, Runs direct x snapshots y ↔ Runs repeated x snapshots y := by
  intro x snapshots y
  simp only [direct, repeated, runs_seq, runs_write]
  constructor
  · rintro ⟨a, z, b, ha, ⟨rfl, rfl⟩, hs⟩
    refine ⟨a, z, [], ha, ⟨[], Function.update z 0 1, [], ⟨rfl, rfl⟩, ?_, rfl⟩, hs⟩
    simp
  · rintro ⟨a, z, b, ha, ⟨c, w, e, ⟨rfl, rfl⟩, ⟨rfl, rfl⟩, rfl⟩, hs⟩
    refine ⟨a, z, [], ha, ⟨rfl, ?_⟩, ?_⟩
    · simp
    · simpa using hs


end RouteExample
