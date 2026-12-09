(** Static scope resolution.

    Computes local variable depths keyed by expression id (ADR 0005) and reports
    static errors analogous to jlox’s Resolver. *)

type function_type = None_fn | Function | Initializer | Method
type class_type = None_class | Class | Subclass

type result = {
  locals : int Syntax.Id_map.t;
  diagnostics : Diagnostic.t list;
}

let resolve program =
  let scopes : (string, bool) Hashtbl.t Stack.t = Stack.create () in
  let locals = ref Syntax.Id_map.empty in
  let diagnostics = ref [] in
  let current_function = ref None_fn in
  let current_class = ref None_class in

  let error (loc : Syntax.loc) message =
    let where = Printf.sprintf " at '%s'" loc.lexeme in
    diagnostics :=
      Diagnostic.compile_at ~line:loc.line ~where message :: !diagnostics
  in

  let begin_scope () = Stack.push (Hashtbl.create 8) scopes in
  let end_scope () = ignore (Stack.pop scopes) in

  let declare (name : Syntax.loc) =
    if not (Stack.is_empty scopes) then
      let scope = Stack.top scopes in
      if Hashtbl.mem scope name.lexeme then
        error name "Already a variable with this name in this scope.";
      Hashtbl.replace scope name.lexeme false
  in

  let define (name : Syntax.loc) =
    if not (Stack.is_empty scopes) then
      Hashtbl.replace (Stack.top scopes) name.lexeme true
  in

  let resolve_local id (name : Syntax.loc) =
    (* Stack.iter visits from top to bottom; cons then rev → top-first. *)
    let top_first =
      let tmp = ref [] in
      Stack.iter (fun s -> tmp := s :: !tmp) scopes;
      List.rev !tmp
    in
    let rec find dist = function
      | [] -> ()
      | scope :: rest ->
          if Hashtbl.mem scope name.lexeme then
            locals := Syntax.Id_map.add id dist !locals
          else find (dist + 1) rest
    in
    find 0 top_first
  in

  let rec resolve_stmts stmts = List.iter resolve_stmt stmts

  and resolve_stmt = function
    | Syntax.Block stmts ->
        begin_scope ();
        resolve_stmts stmts;
        end_scope ()
    | Class { name; superclass; methods } ->
        let enclosing_class = !current_class in
        current_class := Class;
        declare name;
        define name;
        (match superclass with
        | Some (Variable { name = super_name; _ } as super_expr) ->
            if String.equal name.lexeme super_name.lexeme then
              error super_name "A class can't inherit from itself.";
            current_class := Subclass;
            resolve_expr super_expr;
            begin_scope ();
            Hashtbl.replace (Stack.top scopes) "super" true
        | Some _ -> failwith "superclass must be Variable"
        | None -> ());
        begin_scope ();
        Hashtbl.replace (Stack.top scopes) "this" true;
        List.iter
          (fun (meth : Syntax.function_decl) ->
            let ftype =
              if String.equal meth.name.lexeme "init" then Initializer
              else Method
            in
            resolve_function meth ftype)
          methods;
        end_scope ();
        (match superclass with Some _ -> end_scope () | None -> ());
        current_class := enclosing_class
    | Expression expr | Print expr -> resolve_expr expr
    | Function fn ->
        declare fn.name;
        define fn.name;
        resolve_function fn Function
    | If { condition; then_branch; else_branch } ->
        resolve_expr condition;
        resolve_stmt then_branch;
        Option.iter resolve_stmt else_branch
    | Return { keyword; value } ->
        if !current_function = None_fn then
          error keyword "Can't return from top-level code.";
        (match value with
        | Some v ->
            if !current_function = Initializer then
              error keyword "Can't return a value from an initializer.";
            resolve_expr v
        | None -> ())
    | Var { name; initializer_ } ->
        declare name;
        Option.iter resolve_expr initializer_;
        define name
    | While { condition; body } ->
        resolve_expr condition;
        resolve_stmt body

  and resolve_function (fn : Syntax.function_decl) ftype =
    let enclosing = !current_function in
    current_function := ftype;
    begin_scope ();
    List.iter
      (fun (param : Syntax.loc) ->
        declare param;
        define param)
      fn.params;
    resolve_stmts fn.body;
    end_scope ();
    current_function := enclosing

  and resolve_expr = function
    | Assign { id; name; value } ->
        resolve_expr value;
        resolve_local id name
    | Binary { left; right; _ } | Logical { left; right; _ } ->
        resolve_expr left;
        resolve_expr right
    | Call { callee; arguments; _ } ->
        resolve_expr callee;
        List.iter resolve_expr arguments
    | Get { object_; _ } -> resolve_expr object_
    | Grouping { expression; _ } -> resolve_expr expression
    | Literal _ -> ()
    | Set { object_; value; _ } ->
        resolve_expr value;
        resolve_expr object_
    | Super { id; keyword; _ } ->
        if !current_class = None_class then
          error keyword "Can't use 'super' outside of a class."
        else if !current_class <> Subclass then
          error keyword "Can't use 'super' in a class with no superclass.";
        resolve_local id keyword
    | This { id; keyword } ->
        if !current_class = None_class then
          error keyword "Can't use 'this' outside of a class.";
        resolve_local id keyword
    | Unary { right; _ } -> resolve_expr right
    | Variable { id; name } ->
        if
          (not (Stack.is_empty scopes))
          &&
          match Hashtbl.find_opt (Stack.top scopes) name.lexeme with
          | Some false -> true
          | _ -> false
        then error name "Can't read local variable in its own initializer.";
        resolve_local id name
  in

  resolve_stmts program;
  { locals = !locals; diagnostics = List.rev !diagnostics }
