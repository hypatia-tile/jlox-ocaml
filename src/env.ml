(** Nested mutable environments. *)

open Value

let create ?enclosing () =
  { enclosing; values = Hashtbl.create 16 }

let define env name value = Hashtbl.replace env.values name value

let rec ancestor env distance =
  if distance = 0 then env
  else
    match env.enclosing with
    | Some parent -> ancestor parent (distance - 1)
    | None -> failwith "Invalid environment distance"

let get_at env distance name = Hashtbl.find (ancestor env distance).values name

let assign_at env distance name value =
  Hashtbl.replace (ancestor env distance).values name value

exception Runtime_error of Syntax.loc * string

let rec get env (name : Syntax.loc) =
  match Hashtbl.find_opt env.values name.lexeme with
  | Some v -> v
  | None -> (
      match env.enclosing with
      | Some parent -> get parent name
      | None ->
          raise
            (Runtime_error
               (name, Printf.sprintf "Undefined variable '%s'." name.lexeme)))

let rec assign env (name : Syntax.loc) value =
  if Hashtbl.mem env.values name.lexeme then
    Hashtbl.replace env.values name.lexeme value
  else
    match env.enclosing with
    | Some parent -> assign parent name value
    | None ->
        raise
          (Runtime_error
             (name, Printf.sprintf "Undefined variable '%s'." name.lexeme))
