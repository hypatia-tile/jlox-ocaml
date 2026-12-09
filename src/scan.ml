(** Angstrom-based lexical analysis.

    Produces a token list comparable to jlox’s scanner. See ADR 0006. *)

open Angstrom

type scan_error = { line : int; message : string }

let is_digit c = c >= '0' && c <= '9'
let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'
let is_alnum c = is_alpha c || is_digit c

let scan source =
  let line = ref 1 in
  let errors = ref [] in
  let add_error message = errors := { line = !line; message } :: !errors in

  let newline =
    char '\n' >>| fun _ ->
    incr line;
    ()
  in
  let space =
    satisfy (function ' ' | '\r' | '\t' -> true | _ -> false) >>| ignore
  in
  let line_comment =
    string "//" *> skip_while (fun c -> c <> '\n') >>| ignore
  in
  let trivia = skip_many (newline <|> space <|> line_comment) in

  let tok typ lexeme literal =
    { Token.typ; lexeme; literal; line = !line }
  in

  let number =
    (* Only consume '.' when a fractional digit follows so that `123.` and
       `123.foo` leave a DOT token for the parser (jlox scanner behavior). *)
    take_while1 is_digit >>= fun whole ->
    option None (char '.' *> take_while1 is_digit >>| Option.some)
    >>| fun frac ->
    let text =
      match frac with None -> whole | Some f -> whole ^ "." ^ f
    in
    Some (tok Number text (Some (Syntax.LNumber (float_of_string text))))
  in

  (* Lox strings may span lines; newlines inside count toward line numbers. *)
  let string_lit =
    char '"'
    *>
    let rec body acc =
      peek_char >>= function
      | Some '"' ->
          char '"'
          >>| fun _ ->
          let content = String.concat "" (List.rev acc) in
          Some
            (tok String
               ("\"" ^ content ^ "\"")
               (Some (Syntax.LString content)))
      | None ->
          add_error "Unterminated string.";
          return None
      | Some '\n' ->
          char '\n' >>= fun _ ->
          incr line;
          body ("\n" :: acc)
      | Some _ ->
          any_char >>= fun c -> body (String.make 1 c :: acc)
    in
    body []
  in

  let identifier =
    lift2
      (fun first rest ->
        let name = String.make 1 first ^ rest in
        let typ = Token.classify_identifier name in
        let literal =
          match typ with
          | True -> Some (Syntax.LBool true)
          | False -> Some (Syntax.LBool false)
          | Nil -> Some Syntax.LNil
          | _ -> None
        in
        Some (tok typ name literal))
      (satisfy is_alpha) (take_while is_alnum)
  in

  let punct =
    let two a b typ lex =
      char a *> char b >>| fun _ -> Some (tok typ lex None)
    in
    let one c typ lex = char c >>| fun _ -> Some (tok typ lex None) in
    choice
      [
        two '!' '=' Bang_equal "!=";
        two '=' '=' Equal_equal "==";
        two '<' '=' Less_equal "<=";
        two '>' '=' Greater_equal ">=";
        one '(' Left_paren "(";
        one ')' Right_paren ")";
        one '{' Left_brace "{";
        one '}' Right_brace "}";
        one ',' Comma ",";
        one '.' Dot ".";
        one '-' Minus "-";
        one '+' Plus "+";
        one ';' Semicolon ";";
        one '*' Star "*";
        one '!' Bang "!";
        one '=' Equal "=";
        one '<' Less "<";
        one '>' Greater ">";
        one '/' Slash "/";
      ]
  in

  let unexpected =
    any_char >>| fun _ ->
    add_error "Unexpected character.";
    None
  in

  let one_token =
    trivia *> (number <|> string_lit <|> identifier <|> punct <|> unexpected)
  in

  let parser = many one_token <* trivia <* end_of_input in

  match parse_string ~consume:All parser source with
  | Ok tokens ->
      let tokens = List.filter_map Fun.id tokens in
      let eof = { Token.typ = Eof; lexeme = ""; literal = None; line = !line } in
      (tokens @ [ eof ], List.rev !errors)
  | Error msg ->
      add_error ("Scanner failure: " ^ msg);
      ( [ { Token.typ = Eof; lexeme = ""; literal = None; line = !line } ],
        List.rev !errors )
