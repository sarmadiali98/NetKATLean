import NetKATLean.Temporal

open KATLean KATLean.Native
open DyNetKAT.NetKAT
open TemporalNetKAT

namespace TemporalWaypoint

abbrev Packet := FieldDD.Pkt 1 2

def firewall : Packet := fun _ => 1
def exitPacket : Packet := fun _ => 0

def viaFirewall : Policy Packet :=
  .seq (.update (fun _ => firewall)) (.update (fun _ => exitPacket))

def bypass : Policy Packet := .update (fun _ => exitPacket)

def required : Formula Packet := .previous (.atom (fun p => p 0 == 1))

theorem firewall_safe (x : Packet) :
    ∀ h, Rel viaFirewall [x] h → Sat required h := by
  intro h run
  obtain ⟨m, hm, hk⟩ := run
  have em := (update_cons (fun _ => firewall) x [] m).mp hm
  subst m
  have eh := (update_cons (fun _ => exitPacket) firewall [x] h).mp hk
  subst h
  apply (previous_cons _ _ _).mpr
  exact ⟨firewall, [x], rfl, rfl⟩

theorem bypass_unsafe : ¬ (∀ h, Rel bypass [exitPacket] h → Sat required h) := by
  intro safe
  have bad := safe _ ((update_cons (fun _ => exitPacket) exitPacket [] _).mpr rfl)
  have prev := (previous_cons _ _ _).mp bad
  obtain ⟨y, ys, eq, test⟩ := prev
  have hy := (List.cons.inj eq).1
  subst y
  exact Bool.noConfusion test

theorem checker_accepts (x : Packet) :
    assertionCheck viaFirewall required x = true :=
  (assertionCheck_correct _ _ _).mpr (firewall_safe x)

theorem checker_rejects : assertionCheck bypass required exitPacket = false := by
  cases he : assertionCheck bypass required exitPacket with
  | false => rfl
  | true => exact (bypass_unsafe ((assertionCheck_correct _ _ _).mp he)).elim

end TemporalWaypoint
