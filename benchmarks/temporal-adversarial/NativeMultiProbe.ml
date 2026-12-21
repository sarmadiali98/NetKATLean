(* Evaluate the upstream instrumented automaton on a source-IP and port history.
   Build with automata.mli omitted from a disposable source copy to expose
   the upstream representation. No upstream implementation is changed. *)
module Seen = Set.Make(struct
  type t = int * Syntax.update
  let compare (a, p) (b, q) =
    let c = compare a b in
    if c <> 0 then c else Syntax.Update.compare p q
end)

let accepts optimized input src pt =
  let automaton, _ = Automata.instrument optimized (Input.read_from_file input) in
  let rec visit seen todo =
    match todo with
    | [] -> false
    | ((state, packet) as item) :: rest ->
        if Seen.mem item seen then visit seen rest else
        let seen = Seen.add item seen in
        let final = Fdd.eval (Ptmap.find state automaton.Automata.accept) packet in
        if not (Syntax.Updates.is_empty final) then true else
        let transitions = Fdd.eval (Ptmap.find state automaton.Automata.trans) packet in
        let todo = Automata.TInt.fold (fun (next, update) todo ->
          (next, Syntax.merge_right_all packet update) :: todo) transitions rest in
        visit seen todo
  in
  visit Seen.empty [automaton.Automata.initial,
                    Syntax.Update.add (Syntax.Src (Int32.of_string src, 32))
                      (Syntax.Update.singleton (Syntax.Pt pt))]

let () =
  if Array.length Sys.argv <> 5 then
    failwith "usage: native-probe INPUT SRC_INT PORT default|no-opt";
  let optimized = match Sys.argv.(4) with
    | "default" -> true
    | "no-opt" -> false
    | _ -> failwith "unknown mode" in
  let result = accepts optimized Sys.argv.(1) Sys.argv.(2) Sys.argv.(3) in
  Printf.printf "%b\n" result
