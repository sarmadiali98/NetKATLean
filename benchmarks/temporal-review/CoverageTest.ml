(* Exercise the candidate's actual coverage and fall-through functions. *)
open Syntax

let check name value = if not value then failwith name

let () =
  let p = Pt "1" and q = Pt "0" in
  let broad = Src (167772160l, 24) in
  let narrow = Src (167772161l, 32) in
  let other = Src (167772417l, 32) in
  check "different fields overlap" (Fdd.do_overlap [p] [narrow]);
  check "different fields do not imply coverage" (not (Fdd.is_applicable_to [p] [narrow]));
  check "partial overlap" (Fdd.do_overlap [broad] [narrow]);
  check "narrow does not cover broad" (not (Fdd.is_applicable_to [narrow] [broad]));
  check "broad covers narrow" (Fdd.is_applicable_to [broad] [narrow]);
  check "disjoint prefixes" (not (Fdd.do_overlap [broad] [other]));
  check "disjoint values" (not (Fdd.do_overlap [p] [q]));
  check "wildcard covers" (Fdd.is_applicable_to [] [p; narrow]);
  check "extra requirement prevents coverage" (not (Fdd.is_applicable_to [p; narrow] [p]));
  check "equal covers" (Fdd.is_applicable_to [p; narrow] [narrow; p]);
  let drop = Updates.empty and id = Updates.singleton Update.empty in
  let rules = [([p], drop); ([State 1], id); ([], drop)] in
  check "retain drop before overlapping state rule" (Fdd.fall_through_elim rules = rules);
  let redundant = [([p; narrow], drop); ([broad], drop); ([], id)] in
  check "remove covered drop" (Fdd.fall_through_elim redundant = [([broad], drop); ([], id)]);
  print_endline "12 coverage and fall-through checks passed"
