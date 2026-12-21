(* Expose the upstream rule-generation stages in a disposable checkout. *)
let () =
  if Array.length Sys.argv <> 2 then failwith "usage: rules-probe INPUT";
  let automaton, _ = Automata.instrument true (Input.read_from_file Sys.argv.(1)) in
  let raw, optimized1, optimized2, _ = Fdd.rules (Automata.compile automaton) in
  List.iter (fun (name, rules) ->
    Printf.printf "%s\n" name;
    Fdd.write_rules stdout rules)
    ["raw", raw; "optimized-1", optimized1; "optimized-2", optimized2]
