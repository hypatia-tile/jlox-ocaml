(** Lexical tokens produced by the Angstrom-based scanner. *)

type token_type =
  | Left_paren
  | Right_paren
  | Left_brace
  | Right_brace
  | Comma
  | Dot
  | Minus
  | Plus
  | Semicolon
  | Slash
  | Star
  | Bang
  | Bang_equal
  | Equal
  | Equal_equal
  | Greater
  | Greater_equal
  | Less
  | Less_equal
  | Identifier
  | String
  | Number
  | And
  | Class
  | Else
  | False
  | Fun
  | For
  | If
  | Nil
  | Or
  | Print
  | Return
  | Super
  | This
  | True
  | Var
  | While
  | Eof

type t = {
  typ : token_type;
  lexeme : string;
  literal : Syntax.literal option;
  line : int;
}

let keywords =
  [
    ("and", And);
    ("class", Class);
    ("else", Else);
    ("false", False);
    ("for", For);
    ("fun", Fun);
    ("if", If);
    ("nil", Nil);
    ("or", Or);
    ("print", Print);
    ("return", Return);
    ("super", Super);
    ("this", This);
    ("true", True);
    ("var", Var);
    ("while", While);
  ]

let keyword_tbl =
  let t = Hashtbl.create 32 in
  List.iter (fun (k, v) -> Hashtbl.add t k v) keywords;
  t

let classify_identifier name =
  match Hashtbl.find_opt keyword_tbl name with
  | Some typ -> typ
  | None -> Identifier
