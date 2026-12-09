(** Recursive-descent parser over tokens from {!Scan}.

    Grammar follows Appendix I of Crafting Interpreters. Error messages mirror
    jlox so the official suite can match them. *)

exception Parse_error

type result = {
  program : Syntax.program;
  diagnostics : Diagnostic.t list;
}

let loc_of (tok : Token.t) : Syntax.loc =
  { line = tok.line; lexeme = tok.lexeme }

let binary_op_of_token = function
  | Token.Bang_equal -> Syntax.Bang_equal
  | Equal_equal -> Equal_equal
  | Greater -> Greater
  | Greater_equal -> Greater_equal
  | Less -> Less
  | Less_equal -> Less_equal
  | Minus -> Minus
  | Plus -> Plus
  | Slash -> Slash
  | Star -> Star
  | _ -> failwith "binary_op_of_token"

let parse tokens scan_diagnostics =
  let tokens = Array.of_list tokens in
  let current = ref 0 in
  let next_id = ref 0 in
  let diagnostics = ref [] in

  let fresh_id () =
    let id = !next_id in
    incr next_id;
    id
  in

  let peek () = tokens.(!current) in
  let previous () = tokens.(!current - 1) in
  let is_at_end () = (peek ()).Token.typ = Token.Eof in

  let advance () =
    if not (is_at_end ()) then incr current;
    previous ()
  in

  let check typ = (not (is_at_end ())) && (peek ()).Token.typ = typ in

  let match_types types =
    if List.exists check types then (
      ignore (advance ());
      true)
    else false
  in

  let error (tok : Token.t) message =
    let where =
      if tok.Token.typ = Token.Eof then " at end"
      else Printf.sprintf " at '%s'" tok.lexeme
    in
    diagnostics :=
      Diagnostic.compile_at ~line:tok.line ~where message :: !diagnostics;
    Parse_error
  in

  let consume typ message =
    if check typ then advance () else raise (error (peek ()) message)
  in

  let synchronize () =
    ignore (advance ());
    let rec loop () =
      if is_at_end () then ()
      else if (previous ()).Token.typ = Token.Semicolon then ()
      else
        match (peek ()).Token.typ with
        | Class | Fun | Var | For | If | While | Print | Return -> ()
        | _ ->
            ignore (advance ());
            loop ()
    in
    loop ()
  in

  let rec declaration () =
    try
      if match_types [ Token.Class ] then class_declaration ()
      else if match_types [ Fun ] then Syntax.Function (function_ "function")
      else if match_types [ Var ] then var_declaration ()
      else statement ()
    with Parse_error ->
      synchronize ();
      (* Placeholder discarded; errors already recorded. *)
      Syntax.Expression
        (Literal { id = fresh_id (); value = LNil })

  and class_declaration () =
    let name = consume Identifier "Expect class name." in
    let superclass =
      if match_types [ Less ] then
        let super_name = consume Identifier "Expect superclass name." in
        Some
          (Syntax.Variable { id = fresh_id (); name = loc_of super_name })
      else None
    in
    ignore (consume Left_brace "Expect '{' before class body.");
    let methods = ref [] in
    while (not (check Right_brace)) && not (is_at_end ()) do
      methods := function_ "method" :: !methods
    done;
    ignore (consume Right_brace "Expect '}' after class body.");
    Syntax.Class
      { name = loc_of name; superclass; methods = List.rev !methods }

  and function_ kind =
    let name = consume Identifier (Printf.sprintf "Expect %s name." kind) in
    ignore
      (consume Left_paren (Printf.sprintf "Expect '(' after %s name." kind));
    let params = ref [] in
    if not (check Right_paren) then (
      let rec param_loop () =
        if List.length !params >= 255 then
          ignore (error (peek ()) "Can't have more than 255 parameters.");
        params :=
          loc_of (consume Identifier "Expect parameter name.") :: !params;
        if match_types [ Comma ] then param_loop ()
      in
      param_loop ());
    ignore (consume Right_paren "Expect ')' after parameters.");
    ignore
      (consume Left_brace (Printf.sprintf "Expect '{' before %s body." kind));
    let body = block () in
    { Syntax.name = loc_of name; params = List.rev !params; body }

  and var_declaration () =
    let name = consume Identifier "Expect variable name." in
    let initializer_ =
      if match_types [ Equal ] then Some (expression ()) else None
    in
    ignore (consume Semicolon "Expect ';' after variable declaration.");
    Syntax.Var { name = loc_of name; initializer_ }

  and statement () =
    if match_types [ For ] then for_statement ()
    else if match_types [ If ] then if_statement ()
    else if match_types [ Print ] then print_statement ()
    else if match_types [ Return ] then return_statement ()
    else if match_types [ While ] then while_statement ()
    else if match_types [ Left_brace ] then Syntax.Block (block ())
    else expression_statement ()

  and for_statement () =
    ignore (consume Left_paren "Expect '(' after 'for'.");
    let init_clause =
      if match_types [ Semicolon ] then None
      else if match_types [ Var ] then Some (var_declaration ())
      else Some (expression_statement ())
    in
    let condition =
      if not (check Semicolon) then expression ()
      else Syntax.Literal { id = fresh_id (); value = LBool true }
    in
    ignore (consume Semicolon "Expect ';' after loop condition.");
    let increment =
      if not (check Right_paren) then Some (expression ()) else None
    in
    ignore (consume Right_paren "Expect ')' after for clauses.");
    let body = statement () in
    let body =
      match increment with
      | None -> body
      | Some incr -> Syntax.Block [ body; Expression incr ]
    in
    let body = Syntax.While { condition; body } in
    match init_clause with None -> body | Some init -> Block [ init; body ]

  and if_statement () =
    ignore (consume Left_paren "Expect '(' after 'if'.");
    let condition = expression () in
    ignore (consume Right_paren "Expect ')' after if condition.");
    let then_branch = statement () in
    let else_branch =
      if match_types [ Else ] then Some (statement ()) else None
    in
    Syntax.If { condition; then_branch; else_branch }

  and print_statement () =
    let value = expression () in
    ignore (consume Semicolon "Expect ';' after value.");
    Syntax.Print value

  and return_statement () =
    let keyword = previous () in
    let value =
      if check Semicolon then None else Some (expression ())
    in
    ignore (consume Semicolon "Expect ';' after return value.");
    Syntax.Return { keyword = loc_of keyword; value }

  and while_statement () =
    ignore (consume Left_paren "Expect '(' after 'while'.");
    let condition = expression () in
    ignore (consume Right_paren "Expect ')' after condition.");
    let body = statement () in
    Syntax.While { condition; body }

  and expression_statement () =
    let expr = expression () in
    ignore (consume Semicolon "Expect ';' after expression.");
    Syntax.Expression expr

  and block () =
    let stmts = ref [] in
    while (not (check Right_brace)) && not (is_at_end ()) do
      stmts := declaration () :: !stmts
    done;
    ignore (consume Right_brace "Expect '}' after block.");
    List.rev !stmts

  and expression () = assignment ()

  and assignment () =
    let expr = logic_or () in
    if match_types [ Equal ] then (
      let equals = previous () in
      let value = assignment () in
      match expr with
      | Syntax.Variable { name; _ } ->
          Syntax.Assign { id = fresh_id (); name; value }
      | Get { object_; name; _ } ->
          Set { id = fresh_id (); object_; name; value }
      | _ ->
          ignore (error equals "Invalid assignment target.");
          expr)
    else expr

  and logic_or () =
    let rec loop left =
      if match_types [ Or ] then
        let right = logic_and () in
        loop (Syntax.Logical { id = fresh_id (); left; op = Or; right })
      else left
    in
    loop (logic_and ())

  and logic_and () =
    let rec loop left =
      if match_types [ And ] then
        let right = equality () in
        loop (Syntax.Logical { id = fresh_id (); left; op = And; right })
      else left
    in
    loop (equality ())

  and equality () =
    let rec loop left =
      if match_types [ Bang_equal; Equal_equal ] then
        let op_tok = previous () in
        let right = comparison () in
        loop
          (Syntax.Binary
             {
               id = fresh_id ();
               left;
               op = binary_op_of_token op_tok.Token.typ;
               op_loc = loc_of op_tok;
               right;
             })
      else left
    in
    loop (comparison ())

  and comparison () =
    let rec loop left =
      if match_types [ Greater; Greater_equal; Less; Less_equal ] then
        let op_tok = previous () in
        let right = term () in
        loop
          (Syntax.Binary
             {
               id = fresh_id ();
               left;
               op = binary_op_of_token op_tok.Token.typ;
               op_loc = loc_of op_tok;
               right;
             })
      else left
    in
    loop (term ())

  and term () =
    let rec loop left =
      if match_types [ Minus; Plus ] then
        let op_tok = previous () in
        let right = factor () in
        loop
          (Syntax.Binary
             {
               id = fresh_id ();
               left;
               op = binary_op_of_token op_tok.Token.typ;
               op_loc = loc_of op_tok;
               right;
             })
      else left
    in
    loop (factor ())

  and factor () =
    let rec loop left =
      if match_types [ Slash; Star ] then
        let op_tok = previous () in
        let right = unary () in
        loop
          (Syntax.Binary
             {
               id = fresh_id ();
               left;
               op = binary_op_of_token op_tok.Token.typ;
               op_loc = loc_of op_tok;
               right;
             })
      else left
    in
    loop (unary ())

  and unary () =
    if match_types [ Bang; Minus ] then
      let op_tok = previous () in
      let right = unary () in
      let op =
        match op_tok.Token.typ with
        | Bang -> Syntax.Bang
        | Minus -> Minus
        | _ -> assert false
      in
      Syntax.Unary { id = fresh_id (); op; op_loc = loc_of op_tok; right }
    else call ()

  and call () =
    let rec loop expr =
      if match_types [ Left_paren ] then loop (finish_call expr)
      else if match_types [ Dot ] then (
        let name = consume Identifier "Expect property name after '.'." in
        loop (Syntax.Get { id = fresh_id (); object_ = expr; name = loc_of name }))
      else expr
    in
    loop (primary ())

  and finish_call callee =
    let arguments = ref [] in
    if not (check Right_paren) then (
      let rec arg_loop () =
        if List.length !arguments >= 255 then
          ignore (error (peek ()) "Can't have more than 255 arguments.");
        arguments := expression () :: !arguments;
        if match_types [ Comma ] then arg_loop ()
      in
      arg_loop ());
    let paren = consume Right_paren "Expect ')' after arguments." in
    Syntax.Call
      {
        id = fresh_id ();
        callee;
        paren = loc_of paren;
        arguments = List.rev !arguments;
      }

  and primary () =
    if match_types [ False ] then
      Syntax.Literal { id = fresh_id (); value = LBool false }
    else if match_types [ True ] then
      Literal { id = fresh_id (); value = LBool true }
    else if match_types [ Nil ] then
      Literal { id = fresh_id (); value = LNil }
    else if match_types [ Number; String ] then
      let lit =
        match (previous ()).literal with
        | Some v -> v
        | None -> LNil
      in
      Literal { id = fresh_id (); value = lit }
    else if match_types [ Super ] then (
      let keyword = previous () in
      ignore (consume Dot "Expect '.' after 'super'.");
      let method_ = consume Identifier "Expect superclass method name." in
      Super
        {
          id = fresh_id ();
          keyword = loc_of keyword;
          method_ = loc_of method_;
        })
    else if match_types [ This ] then
      This { id = fresh_id (); keyword = loc_of (previous ()) }
    else if match_types [ Identifier ] then
      Variable { id = fresh_id (); name = loc_of (previous ()) }
    else if match_types [ Left_paren ] then (
      let expr = expression () in
      ignore (consume Right_paren "Expect ')' after expression.");
      Grouping { id = fresh_id (); expression = expr })
    else raise (error (peek ()) "Expect expression.")
  in

  let program =
    let stmts = ref [] in
    while not (is_at_end ()) do
      stmts := declaration () :: !stmts
    done;
    List.rev !stmts
  in

  let scan_diags =
    List.map
      (fun (e : Scan.scan_error) ->
        Diagnostic.compile_at_line ~line:e.line e.message)
      scan_diagnostics
  in
  {
    program;
    diagnostics = scan_diags @ List.rev !diagnostics;
  }

let parse_source source =
  let tokens, scan_errors = Scan.scan source in
  parse tokens scan_errors
