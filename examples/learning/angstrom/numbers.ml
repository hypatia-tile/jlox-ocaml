(** Standalone Angstrom demo: number lexemes vs trailing dots.

    Run: dune exec -- examples/learning/angstrom/numbers.exe

    Mirrors the Scan rule used for Lox: a '.' joins a number only when a
    fractional digit follows. Otherwise the '.' remains for a later parser. *)

open Angstrom

let is_digit = function '0' .. '9' -> true | _ -> false

let number =
  take_while1 is_digit >>= fun whole ->
  option None (char '.' *> take_while1 is_digit >>| Option.some)
  >>| fun frac ->
  match frac with None -> whole | Some f -> whole ^ "." ^ f

(** Tokenize a tiny language: NUMBER | DOT | IDENT, separated by nothing. *)
let ident = take_while1 (function 'a' .. 'z' -> true | _ -> false)

let token =
  (number >>| fun n -> "NUMBER(" ^ n ^ ")")
  <|> (char '.' >>| fun _ -> "DOT")
  <|> (ident >>| fun id -> "IDENT(" ^ id ^ ")")

let tokens = many token <* end_of_input

let show input =
  match parse_string ~consume:All tokens input with
  | Ok ts ->
      Printf.printf "%S → [%s]\n" input (String.concat "; " ts)
  | Error e -> Printf.printf "%S → Error %s\n" input e

let () =
  show "123";
  show "123.45";
  show "123.";
  show "123.foo";
  (* Unsafe pattern: consume '.' then decide — leaves the dot eaten when
     returning None without failing the alternative. *)
  let unsafe_number =
    take_while1 is_digit >>= fun whole ->
    char '.'
    *> peek_char
    >>= (function
    | Some c when is_digit c ->
        take_while1 is_digit >>| fun f -> whole ^ "." ^ f
    | _ -> return whole)
  in
  let unsafe_tokens =
    many
      ( (unsafe_number >>| fun n -> "NUMBER(" ^ n ^ ")")
      <|> (char '.' >>| fun _ -> "DOT")
      <|> (ident >>| fun id -> "IDENT(" ^ id ^ ")") )
    <* end_of_input
  in
  Printf.printf "\nUnsafe (dot consumed even without fraction):\n";
  (match parse_string ~consume:All unsafe_tokens "123." with
  | Ok ts ->
      Printf.printf "%S → [%s]\n" "123." (String.concat "; " ts)
  | Error e -> Printf.printf "%S → Error %s\n" "123." e);
  match parse_string ~consume:All unsafe_tokens "123.foo" with
  | Ok ts ->
      Printf.printf "%S → [%s]\n" "123.foo" (String.concat "; " ts)
  | Error e -> Printf.printf "%S → Error %s\n" "123.foo" e
