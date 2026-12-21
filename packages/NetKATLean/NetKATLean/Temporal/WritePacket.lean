import NetKATLean.Temporal.Dispatch

/-! Compile a finite packet transformation using full NetKAT assignments. -/
namespace TemporalNetKAT

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

variable {schema : PacketSchema}

theorem update_at (f : schema.Field) (v : schema.Value f) (x : schema.Packet) :
    schema.model.update f v x f = v := by
  rw [← schema.lookup_eq f (schema.model.update f v x), schema.model.lookup_update]

theorem update_away (f g : schema.Field) (v : schema.Value f)
    (x : schema.Packet) (ne : f ≠ g) :
    schema.model.update f v x g = x g := by
  rw [← schema.lookup_eq g (schema.model.update f v x),
    schema.model.lookup_update_other _ _ _ _ ne, schema.lookup_eq]

def writes (fs : List schema.Field) (p x : schema.Packet) : schema.Packet :=
  fs.foldl (fun y f => schema.model.update f (p f) y) x

theorem writes_away (fs : List schema.Field) (p x : schema.Packet)
    (g : schema.Field) (absent : g ∉ fs) : writes fs p x g = x g := by
  induction fs generalizing x with
  | nil => rfl
  | cons f fs ih =>
    have ne : f ≠ g := fun eq => absent (eq ▸ List.mem_cons_self)
    have hn : g ∉ fs := fun h => absent (List.mem_cons_of_mem _ h)
    change writes fs p (schema.model.update f (p f) x) g = x g
    rw [ih _ hn, update_away _ _ _ _ ne]

theorem writes_at (fs : List schema.Field) (p x : schema.Packet)
    (g : schema.Field) (present : g ∈ fs) : writes fs p x g = p g := by
  induction fs generalizing x with
  | nil => cases present
  | cons f fs ih =>
    change writes fs p (schema.model.update f (p f) x) g = p g
    classical
    by_cases ht : g ∈ fs
    · exact ih _ ht
    · have eq : f = g := (List.mem_cons.mp present).resolve_right ht |>.symm
      subst f
      rw [writes_away _ _ _ _ ht, update_at]

def writeFields (fs : List schema.Field) (p : schema.Packet) : Program schema :=
  match fs with
  | [] => .id
  | f :: rest => .seq (.assign1 f (p f)) (writeFields rest p)

theorem writeFields_correct (fs : List schema.Field) (p : schema.Packet)
    (h k : History schema.Packet) :
    (denote (writeFields fs p)).holds h k ↔
      k = ⟨writes fs p h.head, h.tail⟩ := by
  induction fs generalizing h k with
  | nil => exact eq_comm
  | cons f fs ih =>
    change (∃ m : History schema.Packet,
      m = ⟨schema.model.update f (p f) h.head, h.tail⟩ ∧
      (denote (writeFields fs p)).holds m k) ↔ _
    constructor
    · rintro ⟨m, rfl, hm⟩
      exact (ih _ _).mp hm
    · intro hk
      exact ⟨_, rfl, (ih _ _).mpr hk⟩

noncomputable def allFields (schema : PacketSchema) : List schema.Field :=
  letI := schema.fieldFinite
  Finset.univ.toList

theorem allFields_mem (f : schema.Field) : f ∈ allFields schema := by
  classical
  letI := schema.fieldFinite
  simp [allFields]

noncomputable def writePacket (p : schema.Packet) : Program schema :=
  writeFields (allFields schema) p

theorem writePacket_correct (p : schema.Packet) (h k : History schema.Packet) :
    (denote (writePacket p)).holds h k ↔ k = ⟨p, h.tail⟩ := by
  have eq : writes (allFields schema) p h.head = p := by
    funext f
    exact writes_at _ _ _ _ (allFields_mem f)
  rw [writePacket, writeFields_correct, eq]

end TemporalNetKAT
