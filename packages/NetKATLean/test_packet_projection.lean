import NetKATLean.Core.PacketProjection

open DyNetKAT.NetKAT
open DyNetKAT.NetKAT.SPP

private def fullSet := ((allPackets (n := 2) 1).run {}).1

private theorem fullSet_spec (x y : FieldDD.Pkt 1 2) :
    eval 1 fullSet.val x y ↔ True := by
  rw [fullSet.property]

private def image := ((projectImage 1 fullSet.val (unitD 1)
  (fun _ => True) fullSet_spec).run {}).1

private def preimage := ((projectPreimage 1 fullSet.val (unitD 1)
  (fun _ => True) fullSet_spec).run {}).1

example (x y : FieldDD.Pkt 1 2) :
    eval 1 image.val x y ↔ ∃ z, True ∧ eval 1 (unitD 1) z y := by
  rw [image.property]

example (x y : FieldDD.Pkt 1 2) :
    eval 1 preimage.val x y ↔ x = y ∧ ∃ z, eval 1 (unitD 1) x z ∧ True := by
  rw [preimage.property]

example (a : D 2 1) (x y : FieldDD.Pkt 1 2) :
    eval 1 ((projectDomain 1 a).run {}).1.val x y ↔
      x = y ∧ ∃ z, eval 1 a x z := by
  rw [((projectDomain 1 a).run {}).1.property]

example (a : D 2 1) (x y : FieldDD.Pkt 1 2) :
    eval 1 ((projectRange 1 a).run {}).1.val x y ↔ ∃ z, eval 1 a z y := by
  rw [((projectRange 1 a).run {}).1.property]
