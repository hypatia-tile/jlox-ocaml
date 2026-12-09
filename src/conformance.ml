(** Run vendored Crafting Interpreters tests against this Lox implementation. *)

type expectation =
  | Output of string
  | Compile_error of string
  | Runtime_error of { line : int; message : string }

type test_case = {
  path : string;
  expectations : expectation list;
  expected_exit : int;
}

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let skip_prefixes = [ "scanning/"; "expressions/"; "benchmark/"; "limit/" ]
let skip_files = [ "number/nan_equality.lox" ]

let should_skip rel =
  List.exists (fun p -> starts_with ~prefix:p rel) skip_prefixes
  || List.mem rel skip_files

let read_lines path =
  let ic = open_in_bin path in
  let rec loop acc =
    match input_line ic with
    | line -> loop (line :: acc)
    | exception End_of_file ->
        close_in ic;
        List.rev acc
  in
  loop []

let parse_test path rel =
  if should_skip rel then None
  else
    let lines = read_lines path in
    let expectations = ref [] in
    let expected_exit = ref 0 in
    let valid = ref true in
    let re_nontest = Str.regexp_string "// nontest" in
    let re_output = Str.regexp "// expect: \\(.*\\)" in
    let re_runtime = Str.regexp "// expect runtime error: \\(.*\\)" in
    let re_error_line =
      Str.regexp "// \\[\\(\\(java\\|c\\) \\)?line \\([0-9]+\\)\\] \\(Error.*\\)"
    in
    let re_error = Str.regexp "// \\(Error.*\\)" in
    List.iteri
      (fun i line ->
        let line_num = i + 1 in
        if Str.string_match re_nontest line 0 then valid := false
        else if
          try
            ignore (Str.search_forward re_output line 0);
            true
          with Not_found -> false
        then
          expectations := Output (Str.matched_group 1 line) :: !expectations
        else if
          try
            ignore (Str.search_forward re_runtime line 0);
            true
          with Not_found -> false
        then (
          expectations :=
            Runtime_error
              { line = line_num; message = Str.matched_group 1 line }
            :: !expectations;
          expected_exit := 70)
        else if
          try
            ignore (Str.search_forward re_error_line line 0);
            true
          with Not_found -> false
        then (
          let lang = try Str.matched_group 2 line with Not_found -> "" in
          let err_line = Str.matched_group 3 line in
          let msg = Str.matched_group 4 line in
          if lang = "" || lang = "java" then (
            expectations :=
              Compile_error (Printf.sprintf "[%s] %s" err_line msg)
              :: !expectations;
            expected_exit := 65))
        else if
          try
            ignore (Str.search_forward re_error line 0);
            true
          with Not_found -> false
        then (
          expectations :=
            Compile_error
              (Printf.sprintf "[%d] %s" line_num (Str.matched_group 1 line))
            :: !expectations;
          expected_exit := 65))
      lines;
    if not !valid then None
    else
      Some
        {
          path;
          expectations = List.rev !expectations;
          expected_exit = !expected_exit;
        }

let collect_tests root =
  let tests = ref [] in
  let rec walk dir rel =
    let entries = Sys.readdir dir |> Array.to_list |> List.sort String.compare in
    List.iter
      (fun name ->
        if name = "README.md" then ()
        else
          let path = Filename.concat dir name in
          let rel' = if rel = "" then name else Filename.concat rel name in
          if Sys.is_directory path then walk path rel'
          else if Filename.check_suffix name ".lox" then
            match parse_test path rel' with
            | Some t -> tests := (rel', t) :: !tests
            | None -> ())
      entries
  in
  walk root "";
  List.rev !tests

let run_interpreter lox_bin path =
  let stdout_r, stdout_w = Unix.pipe () in
  let stderr_r, stderr_w = Unix.pipe () in
  let pid =
    Unix.create_process lox_bin [| lox_bin; path |] Unix.stdin stdout_w stderr_w
  in
  Unix.close stdout_w;
  Unix.close stderr_w;
  let read_fd fd =
    let ic = Unix.in_channel_of_descr fd in
    let rec loop acc =
      match input_line ic with
      | line -> loop (line :: acc)
      | exception End_of_file -> List.rev acc
    in
    let lines = loop [] in
    close_in ic;
    lines
  in
  let stdout = read_fd stdout_r in
  let stderr = read_fd stderr_r in
  let _, status = Unix.waitpid [] pid in
  let exit_code =
    match status with
    | WEXITED c -> c
    | WSIGNALED _ -> 128
    | WSTOPPED _ -> 128
  in
  (exit_code, stdout, stderr)

let syntax_error_re = Str.regexp "\\[line \\([0-9]+\\)\\] \\(Error.*\\)"
let stack_trace = Str.regexp "\\[line \\([0-9]+\\)\\]"

let validate case exit_code stdout stderr =
  let failures = ref [] in
  let fail msg = failures := msg :: !failures in
  let expected_outputs =
    List.filter_map (function Output t -> Some t | _ -> None) case.expectations
  in
  let expected_compile =
    List.filter_map
      (function Compile_error s -> Some s | _ -> None)
      case.expectations
  in
  let expected_runtime =
    List.find_map
      (function
        | Runtime_error { line; message } -> Some (line, message)
        | _ -> None)
      case.expectations
  in
  (match expected_runtime with
  | Some (line, message) -> (
      match stderr with
      | first :: rest ->
          if first <> message then (
            fail (Printf.sprintf "Expected runtime error '%s' and got:" message);
            fail first);
          let found =
            List.exists
              (fun l ->
                Str.string_match stack_trace l 0
                && int_of_string (Str.matched_group 1 l) = line)
              rest
          in
          if not found then
            fail
              (Printf.sprintf
                 "Expected runtime error on line %d but stack missing/wrong." line)
      | [] ->
          fail
            (Printf.sprintf "Expected runtime error '%s' and got none." message))
  | None ->
      let found = ref [] in
      List.iter
        (fun line ->
          if Str.string_match syntax_error_re line 0 then
            let e =
              Printf.sprintf "[%s] %s" (Str.matched_group 1 line)
                (Str.matched_group 2 line)
            in
            if List.mem e expected_compile then found := e :: !found
            else (
              fail "Unexpected error:";
              fail line)
          else if line <> "" then (
            fail "Unexpected output on stderr:";
            fail line))
        stderr;
      List.iter
        (fun e ->
          if not (List.mem e !found) then
            fail (Printf.sprintf "Missing expected error: %s" e))
        expected_compile);
  if exit_code <> case.expected_exit then
    fail
      (Printf.sprintf "Expected return code %d and got %d." case.expected_exit
         exit_code);
  let stdout =
    match List.rev stdout with "" :: rest -> List.rev rest | _ -> stdout
  in
  let rec compare_out exp got =
    match (exp, got) with
    | [], [] -> ()
    | e :: es, g :: gs ->
        if e <> g then
          fail (Printf.sprintf "Expected output '%s' and got '%s'." e g);
        compare_out es gs
    | e :: _, [] -> fail (Printf.sprintf "Missing expected output '%s'." e)
    | [], g :: _ -> fail (Printf.sprintf "Unexpected output '%s'." g)
  in
  compare_out expected_outputs stdout;
  List.rev !failures

let () =
  let root, lox_bin =
    match Array.to_list Sys.argv with
    | [ _; root; bin ] -> (root, bin)
    | [ _; root ] -> (root, "./_build/default/src/main.exe")
    | _ ->
        Printf.eprintf "Usage: conformance <test-root> [lox-binary]\n";
        exit 2
  in
  let tests = collect_tests root in
  let passed = ref 0 in
  let failed = ref 0 in
  List.iter
    (fun (rel, case) ->
      let exit_code, stdout, stderr = run_interpreter lox_bin case.path in
      let failures = validate case exit_code stdout stderr in
      if failures = [] then incr passed
      else (
        incr failed;
        Printf.printf "FAIL %s\n" rel;
        List.iter (fun f -> Printf.printf "  %s\n" f) failures))
    tests;
  Printf.printf "Passed: %d  Failed: %d  Total: %d\n" !passed !failed
    (!passed + !failed);
  if !failed > 0 then exit 1
