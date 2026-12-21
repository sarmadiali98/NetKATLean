import NetKATLean.Temporal.CompilerSimulation
import NetKATLean.Temporal.MemoryFin
import NetKATLean.Full

/-! Uniform finite-field encoding for the symbolic full-history checker. -/
namespace TemporalNetKAT

open KATLean KATLean.Native
open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.Full

def uniformPack {d n : Nat} (a : Formula (FieldDD.Pkt d n))
    (p : FieldDD.Pkt d n × Memory a) : FieldDD.Pkt (d + 1) (n + width a) :=
  Fin.snoc (fun i => Fin.castAdd (width a) (p.1 i))
    (Fin.natAdd n (memoryEquivFin a p.2))

theorem uniformPack_injective {d n : Nat} (a : Formula (FieldDD.Pkt d n)) :
    Function.Injective (uniformPack a) := by
  intro p q eq
  have last := congrFun eq (Fin.last d)
  simp only [uniformPack, Fin.snoc_last] at last
  have mem : p.2 = q.2 := (memoryEquivFin a).injective ((Fin.natAdd_inj _).mp last)
  have pkt : p.1 = q.1 := by
    funext i
    have hi := congrFun eq i.castSucc
    simp only [uniformPack, Fin.snoc_castSucc] at hi
    exact Fin.castAdd_injective _ _ hi
  exact Prod.ext pkt mem

def packetList (n : Nat) : (d : Nat) → List (FieldDD.Pkt d n)
  | 0 => [Fin.elim0]
  | d + 1 => (List.finRange n).flatMap fun v =>
      (packetList n d).map (Fin.cons v)

theorem packetList_complete (n d : Nat) (p : FieldDD.Pkt d n) :
    p ∈ packetList n d := by
  induction d with
  | zero =>
    have eq : p = Fin.elim0 := funext fun i => i.elim0
    simp [packetList, eq]
  | succ d ih =>
    exact List.mem_flatMap.mpr ⟨p 0, List.mem_finRange _,
      List.mem_map.mpr ⟨Fin.tail p, ih _, Fin.cons_self_tail p⟩⟩

def uniformKeys {d n : Nat} (a : Formula (FieldDD.Pkt d n)) :
    List (FieldDD.Pkt d n × Memory a) :=
  (packetList n d).flatMap fun p =>
    (List.finRange (width a)).map fun i => (p, (memoryEquivFin a).symm i)

theorem uniformKeys_complete {d n : Nat} (a : Formula (FieldDD.Pkt d n))
    (p : FieldDD.Pkt d n × Memory a) : p ∈ uniformKeys a := by
  apply List.mem_flatMap.mpr
  refine ⟨p.1, packetList_complete _ _ _, ?_⟩
  exact List.mem_map.mpr ⟨memoryEquivFin a p.2, List.mem_finRange _,
    by simp⟩

def uniformCode {d n : Nat} (a : Formula (FieldDD.Pkt d n))
    (p : GuardedPolicy (FieldDD.Pkt d n)) :
    SPPProgram (d + 1) (n + width a) :=
  code a (uniformPack a) (uniformKeys a) (List.finRange (d + 1)) p

theorem uniformCode_simulates {d n : Nat} (a : Formula (FieldDD.Pkt d n))
    (p : GuardedPolicy (FieldDD.Pkt d n)) :
    Simulates (encodeHist a (schema := FieldDD.schema (d+1) (n + width a)) (uniformPack a))
      (sourceRel a p) (denote (uniformCode a p)).holds :=
  code_simulates (schema := FieldDD.schema (d+1) (n + width a)) a (uniformPack a) (uniformKeys a) (List.finRange (d+1))
    (uniformKeys_complete a) (fun f => List.mem_finRange f) (uniformPack_injective a) p

end TemporalNetKAT
