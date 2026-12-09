(** Command-line entrypoint. Exit codes follow jlox / sysexits conventions. *)

let usage () =
  Printf.printf "Usage: lox [script]\n";
  exit 64

let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let s = really_input_string ic len in
  close_in ic;
  s

let run_source ~isolated source =
  let result =
    if isolated then Driver.run_isolated source else Driver.run source
  in
  if result.stdout <> "" then print_string result.stdout;
  if result.diagnostics <> [] then
    Diagnostic.report_all stderr result.diagnostics;
  if result.runtime_error then exit 70;
  if result.diagnostics <> [] then exit 65

let run_file path =
  let source = read_file path in
  (* Each file gets a fresh interpreter, matching jlox’s process-per-file tests. *)
  run_source ~isolated:true source

let run_prompt () =
  try
    while true do
      print_string "> ";
      flush stdout;
      let line = input_line stdin in
      let result = Driver.run line in
      if result.stdout <> "" then print_string result.stdout;
      if result.diagnostics <> [] then
        Diagnostic.report_all stderr result.diagnostics
    done
  with End_of_file -> ()

let () =
  match Array.to_list Sys.argv with
  | [ _ ] -> run_prompt ()
  | [ _; path ] -> run_file path
  | _ -> usage ()
