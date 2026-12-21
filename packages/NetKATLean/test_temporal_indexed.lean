import NetKATLean.Temporal

open KATLean KATLean.Native
open DyNetKAT.NetKAT
open TemporalNetKAT

private def tests : List (Formula (FieldDD.Pkt 1 2)) :=
  [.atom (fun p => p 0 == 0), .atom (fun p => p 0 == 1)]

private def route : IndexedPolicy (FieldDD.Pkt 1 2) (Index tests) :=
  .seq (.guard none) (.guard (some none))

private def setOne : FieldDD.Pkt 1 2 → FieldDD.Pkt 1 2 :=
  fun _ _ => 1

private def changedRoute : IndexedPolicy (FieldDD.Pkt 1 2) (Index tests) :=
  .seq (.guard none) (.seq (.update setOne) (.guard (some none)))

example (h : List (FieldDD.Pkt 1 2)) :
    readIndex tests (some none) (historyMemory (bundle tests) h) = true ↔
      Sat (indexed tests (some none)) h :=
  readIndex_correct _ _ _

example (x : FieldDD.Pkt 1 2) :
    bundledCheckAt tests route x = true ↔ indexedSafeAt (indexed tests) route x :=
  bundledCheckAt_correct _ _ _

example (x : FieldDD.Pkt 1 2) :
    bundledCheckAt tests changedRoute x = true ↔
      indexedSafeAt (indexed tests) changedRoute x :=
  bundledCheckAt_correct _ _ _

#print axioms TemporalNetKAT.indexedCode_simulates
#print axioms TemporalNetKAT.bundledCheckAt_correct

#guard bundledCheckAt tests route (fun _ => 0)
#guard !bundledCheckAt tests changedRoute (fun _ => 0)

private def setZero : FieldDD.Pkt 1 2 → FieldDD.Pkt 1 2 :=
  fun _ _ => 0

private def writeOne : Policy (FieldDD.Pkt 1 2) := .update setOne
private def writeZero : Policy (FieldDD.Pkt 1 2) := .update setZero

#guard equivalenceCheckAt writeOne (.union writeOne writeOne) (fun _ => 0)
#guard !equivalenceCheckAt writeOne writeZero (fun _ => 0)

example (x : FieldDD.Pkt 1 2) :
    equivalenceCheckAt writeOne writeZero x = true ↔ equivalentAt writeOne writeZero x :=
  equivalenceCheckAt_correct _ _ _

#print axioms TemporalNetKAT.equivalenceCheckAt_correct

example (p : Policy (FieldDD.Pkt 1 2)) (a : Formula (FieldDD.Pkt 1 2)) :
    assertionAll p a = true ↔ ∀ x h, Rel p [x] h → Sat a h :=
  assertionAll_correct _ _

example (p q : Policy (FieldDD.Pkt 1 2)) :
    equivalenceAll p q = true ↔ ∀ x, equivalentAt p q x :=
  equivalenceAll_correct _ _

private def isOne : Formula (FieldDD.Pkt 1 2) := .atom (fun p => p 0 == 1)

#guard assertionCheck writeOne isOne (fun _ => 0)
#guard !assertionCheck writeZero isOne (fun _ => 0)

example (x : FieldDD.Pkt 1 2) :
    Rel (setField (0 : Fin 1) (1 : Fin 2)) [x]
      [Function.update x 0 1, x] :=
  (setField_correct _ _ _ _ _).mpr rfl

-- An unchanged update still creates a previous state.
private def previousExists : Formula (FieldDD.Pkt 0 1) :=
  .previous (.atom (fun _ => true))

#guard assertionCheck (.update id) previousExists Fin.elim0
#guard !assertionCheck (.test (.atom (fun _ => true))) previousExists Fin.elim0

private def flipPacket (p : FieldDD.Pkt 1 2) : FieldDD.Pkt 1 2 :=
  fun i => if p i = 0 then 1 else 0

#guard (constantCandidate setOne).isSome
#guard (constantCandidate flipPacket).isNone
#guard assertionCheck (.seq (.update flipPacket) (.update flipPacket))
  (.previous isOne) (fun _ => 0)
#guard !assertionCheck (.update flipPacket) (.previous isOne) (fun _ => 0)

example (a : Formula (FieldDD.Pkt 1 2)) (f : FieldDD.Pkt 1 2 → FieldDD.Pkt 1 2)
    (h : History (FieldDD.Pkt 1 2)) (out : History (FieldDD.Pkt 2 (2 + width a))) :
    (DyNetKAT.NetKAT.Full.denote (factoredUpdate a f)).holds
      (encodeHist (schema := FieldDD.schema 2 (2 + width a)) a (uniformPack a) h) out ↔
    out = encodeHist (schema := FieldDD.schema 2 (2 + width a)) a (uniformPack a)
      (h.prepend (f h.head)) :=
  factoredUpdate_out _ _ _ _
