(** Tree-walk evaluator. *)

exception Return of Value.t

type t = {
  globals : Value.env;
  mutable environment : Value.env;
  mutable locals : int Syntax.Id_map.t;
  mutable stdout_buf : Buffer.t;
  mutable runtime_error : Diagnostic.t option;
}

let create () =
  let globals = Env.create () in
  Env.define globals "clock"
    (Fun
       {
         name = "clock";
         arity = 0;
         is_initializer = false;
         declaration = None;
         closure = globals;
         native =
           Some
             (fun _ ->
               Number (Unix.gettimeofday ()));
       });
  {
    globals;
    environment = globals;
    locals = Syntax.Id_map.empty;
    stdout_buf = Buffer.create 256;
    runtime_error = None;
  }

let look_up_variable interp (name : Syntax.loc) id =
  match Syntax.Id_map.find_opt id interp.locals with
  | Some distance -> Env.get_at interp.environment distance name.lexeme
  | None -> Env.get interp.globals name

let rec bind_method func instance =
  let closure = Env.create ~enclosing:func.Value.closure () in
  Env.define closure "this" (Instance instance);
  { func with closure }

and call interp (callee : Value.t) (paren : Syntax.loc) arguments =
  match callee with
  | Fun func ->
      if List.length arguments <> func.arity then
        raise
          (Env.Runtime_error
             ( paren,
               Printf.sprintf "Expected %d arguments but got %d." func.arity
                 (List.length arguments) ));
      (match func.native with
      | Some f -> f arguments
      | None ->
          let declaration =
            match func.declaration with
            | Some d -> d
            | None -> failwith "missing function declaration"
          in
          let env = Env.create ~enclosing:func.closure () in
          List.iter2
            (fun (param : Syntax.loc) arg -> Env.define env param.lexeme arg)
            declaration.params arguments;
          (try
             execute_block interp declaration.body env;
             if func.is_initializer then Env.get_at func.closure 0 "this"
             else Nil
           with Return value ->
             if func.is_initializer then Env.get_at func.closure 0 "this"
             else value))
  | Class klass ->
      let instance =
        { Value.klass; fields = Hashtbl.create 8 }
      in
      let init = Value.find_method klass "init" in
      (match init with
      | Some initializer_ ->
          ignore
            (call interp
               (Fun (bind_method initializer_ instance))
               paren arguments)
      | None ->
          if List.length arguments <> 0 then
            raise
              (Env.Runtime_error
                 ( paren,
                   Printf.sprintf "Expected 0 arguments but got %d."
                     (List.length arguments) )));
      Instance instance
  | _ ->
      raise
        (Env.Runtime_error (paren, "Can only call functions and classes."))

and evaluate interp expr =
  match expr with
  | Syntax.Literal { value; _ } -> (
      match value with
      | LNil -> Value.Nil
      | LBool b -> Bool b
      | LNumber n -> Number n
      | LString s -> String s)
  | Grouping { expression; _ } -> evaluate interp expression
  | Unary { op; op_loc; right; _ } -> (
      let operand = evaluate interp right in
      match op with
      | Bang -> Bool (not (Value.is_truthy operand))
      | Minus -> (
          match operand with
          | Number n -> Number (-.n)
          | _ ->
              raise
                (Env.Runtime_error (op_loc, "Operand must be a number."))))
  | Binary { left; op; op_loc; right; _ } -> (
      let l = evaluate interp left in
      let r = evaluate interp right in
      let numbers fail_msg =
        match (l, r) with
        | Number a, Number b -> (a, b)
        | _ -> raise (Env.Runtime_error (op_loc, fail_msg))
      in
      match op with
      | Bang_equal -> Bool (not (Value.is_equal l r))
      | Equal_equal -> Bool (Value.is_equal l r)
      | Greater ->
          let a, b = numbers "Operands must be numbers." in
          Bool (a > b)
      | Greater_equal ->
          let a, b = numbers "Operands must be numbers." in
          Bool (a >= b)
      | Less ->
          let a, b = numbers "Operands must be numbers." in
          Bool (a < b)
      | Less_equal ->
          let a, b = numbers "Operands must be numbers." in
          Bool (a <= b)
      | Minus ->
          let a, b = numbers "Operands must be numbers." in
          Number (a -. b)
      | Slash ->
          let a, b = numbers "Operands must be numbers." in
          Number (a /. b)
      | Star ->
          let a, b = numbers "Operands must be numbers." in
          Number (a *. b)
      | Plus -> (
          match (l, r) with
          | Number a, Number b -> Number (a +. b)
          | String a, String b -> String (a ^ b)
          | _ ->
              raise
                (Env.Runtime_error
                   (op_loc, "Operands must be two numbers or two strings."))))
  | Logical { left; op; right; _ } ->
      let l = evaluate interp left in
      (match op with
      | Or -> if Value.is_truthy l then l else evaluate interp right
      | And -> if not (Value.is_truthy l) then l else evaluate interp right)
  | Variable { id; name } -> look_up_variable interp name id
  | Assign { id; name; value } ->
      let v = evaluate interp value in
      (match Syntax.Id_map.find_opt id interp.locals with
      | Some distance -> Env.assign_at interp.environment distance name.lexeme v
      | None -> Env.assign interp.globals name v);
      v
  | Call { callee; paren; arguments; _ } ->
      let callee_v = evaluate interp callee in
      let args = List.map (evaluate interp) arguments in
      call interp callee_v paren args
  | Get { object_; name; _ } -> (
      match evaluate interp object_ with
      | Instance instance -> (
          match Hashtbl.find_opt instance.fields name.lexeme with
          | Some v -> v
          | None -> (
              match Value.find_method instance.klass name.lexeme with
              | Some m -> Fun (bind_method m instance)
              | None ->
                  raise
                    (Env.Runtime_error
                       ( name,
                         Printf.sprintf "Undefined property '%s'." name.lexeme
                       ))))
      | _ ->
          raise (Env.Runtime_error (name, "Only instances have properties.")))
  | Set { object_; name; value; _ } -> (
      match evaluate interp object_ with
      | Instance instance ->
          let v = evaluate interp value in
          Hashtbl.replace instance.fields name.lexeme v;
          v
      | _ -> raise (Env.Runtime_error (name, "Only instances have fields.")))
  | This { id; keyword } -> look_up_variable interp keyword id
  | Super { id; method_; _ } ->
      let distance = Syntax.Id_map.find id interp.locals in
      let superclass =
        match Env.get_at interp.environment distance "super" with
        | Class c -> c
        | _ -> failwith "super is not a class"
      in
      let instance =
        match Env.get_at interp.environment (distance - 1) "this" with
        | Instance i -> i
        | _ -> failwith "this is not an instance"
      in
      (match Value.find_method superclass method_.lexeme with
      | Some m -> Fun (bind_method m instance)
      | None ->
          raise
            (Env.Runtime_error
               ( method_,
                 Printf.sprintf "Undefined property '%s'." method_.lexeme )))

and execute_block interp stmts env =
  let previous = interp.environment in
  interp.environment <- env;
  Fun.protect
    ~finally:(fun () -> interp.environment <- previous)
    (fun () -> List.iter (execute interp) stmts)

and execute interp = function
  | Syntax.Expression expr -> ignore (evaluate interp expr)
  | Print expr ->
      let v = evaluate interp expr in
      Buffer.add_string interp.stdout_buf (Value.stringify v);
      Buffer.add_char interp.stdout_buf '\n'
  | Var { name; initializer_ } ->
      let value =
        match initializer_ with
        | Some e -> evaluate interp e
        | None -> Nil
      in
      Env.define interp.environment name.lexeme value
  | Block stmts ->
      execute_block interp stmts (Env.create ~enclosing:interp.environment ())
  | If { condition; then_branch; else_branch } ->
      if Value.is_truthy (evaluate interp condition) then
        execute interp then_branch
      else Option.iter (execute interp) else_branch
  | While { condition; body } ->
      while Value.is_truthy (evaluate interp condition) do
        execute interp body
      done
  | Function fn ->
      let func : Value.func =
        {
          name = fn.name.lexeme;
          arity = List.length fn.params;
          is_initializer = false;
          declaration = Some fn;
          closure = interp.environment;
          native = None;
        }
      in
      Env.define interp.environment fn.name.lexeme (Fun func)
  | Return { value; _ } ->
      let v =
        match value with Some e -> evaluate interp e | None -> Nil
      in
      raise (Return v)
  | Class { name; superclass; methods } ->
      let super_val =
        match superclass with
        | Some expr -> (
            match evaluate interp expr with
            | Class _ as c -> c
            | _ ->
                let loc =
                  match expr with
                  | Variable { name; _ } -> name
                  | _ -> name
                in
                raise
                  (Env.Runtime_error (loc, "Superclass must be a class.")))
        | None -> Nil
      in
      Env.define interp.environment name.lexeme Nil;
      let enclosing_env = interp.environment in
      (match super_val with
      | Class _ ->
          interp.environment <-
            Env.create ~enclosing:interp.environment ();
          Env.define interp.environment "super" super_val
      | _ -> ());
      let method_table = Hashtbl.create 16 in
      List.iter
        (fun (meth : Syntax.function_decl) ->
          let func : Value.func =
            {
              name = meth.name.lexeme;
              arity = List.length meth.params;
              is_initializer = String.equal meth.name.lexeme "init";
              declaration = Some meth;
              closure = interp.environment;
              native = None;
            }
          in
          Hashtbl.replace method_table meth.name.lexeme func)
        methods;
      let klass : Value.class_ =
        {
          name = name.lexeme;
          superclass =
            (match super_val with Class c -> Some c | _ -> None);
          methods = method_table;
        }
      in
      if match super_val with Class _ -> true | _ -> false then
        interp.environment <- enclosing_env;
      Env.assign interp.environment name (Class klass)

let interpret interp program locals =
  interp.locals <- locals;
  interp.stdout_buf <- Buffer.create 256;
  interp.runtime_error <- None;
  try
    List.iter (execute interp) program;
    Buffer.contents interp.stdout_buf
  with Env.Runtime_error (loc, message) ->
    interp.runtime_error <-
      Some (Diagnostic.runtime ~line:loc.line message);
    Buffer.contents interp.stdout_buf
