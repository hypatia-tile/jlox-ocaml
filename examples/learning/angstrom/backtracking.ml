(** Standalone Angstrom demo: choice and backtracking.

    Run: dune exec -- examples/learning/angstrom/backtracking.exe

    Independent of the Lox interpreter. Illustrates why a failed alternative
    restores the input position — the property Scan relies on for trailing dots. *)

open Angstrom

let run ~consume label parser input =
  match parse_string ~consume parser input with
  | Ok v -> Printf.printf "%s on %S → Ok %S\n" label input v
  | Error e -> Printf.printf "%s on %S → Error %s\n" label input e

let () =
  (* Prefer the two-character token; fall back to one character. *)
  let bang_equal =
    (string "!=" >>| fun _ -> "BANG_EQUAL")
    <|> (string "!" >>| fun _ -> "BANG")
  in
  run ~consume:All "choice" bang_equal "!=";
  run ~consume:All "choice" bang_equal "!";

  (* option: on failure of the inner parser, succeed with default and restore.
     Use Prefix so a following character is allowed — we only care that "xZ"
     yields "x" rather than failing the digit alternative permanently. *)
  let digit = satisfy (function '0' .. '9' -> true | _ -> false) in
  let optional_digit =
    lift2
      (fun a b -> a ^ b)
      (string "x")
      (option "" (digit >>| String.make 1))
  in
  run ~consume:Prefix "option-present" optional_digit "x7";
  run ~consume:Prefix "option-absent" optional_digit "xZ";

  (* After a failed char 'Z', input is restored so we can still consume 'Y'. *)
  let after_failed_z =
    string "x"
    *> ( (char 'Z' >>| fun _ -> "ate-Z")
       <|> (any_char >>| fun c -> Printf.sprintf "still-%c" c) )
  in
  run ~consume:All "restored-consume" after_failed_z "xY"
