import NetKATLean.Full
open KATLean KATLean.Native
namespace DyNetKAT.NetKAT.Full

def recordAt (v : Fin 2) : SPPProgram 1 2 :=
  .seq (.assign1 (0 : Fin 1) v) .dup

theorem recordAt_emits (v : Fin 2) (x : FieldDD.Pkt 1 2) :
    let y := (FieldDD.schema 1 2).model.update (0 : Fin 1) v x
    Emits (recordAt v) x [y] y := by
  exact .seq (.assign _ _ _) (.dup _)

def deliver : SPPProgram 1 2 := .assign1 (0 : Fin 1) (1 : Fin 2)

def viaWaypoint : SPPProgram 1 2 := .seq (recordAt 0) deliver
def bypass : SPPProgram 1 2 := .seq (recordAt 1) deliver

#guard regionCheck viaWaypoint viaWaypoint
#guard !regionCheck viaWaypoint bypass

theorem waypoint_check_agrees :
    regionCheck viaWaypoint bypass = check viaWaypoint bypass :=
  regionCheck_eq_check _ _

end DyNetKAT.NetKAT.Full
