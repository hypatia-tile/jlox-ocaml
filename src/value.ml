(** Runtime values for the Lox interpreter. *)

type t =
  | Nil
  | Bool of bool
  | Number of float
  | String of string
  | Fun of func
  | Class of class_
  | Instance of instance

and func = {
  name : string;
  arity : int;
  is_initializer : bool;
  declaration : Syntax.function_decl option;
  closure : env;
  native : (t list -> t) option;
}

and class_ = {
  name : string;
  superclass : class_ option;
  methods : (string, func) Hashtbl.t;
}

and instance = {
  klass : class_;
  fields : (string, t) Hashtbl.t;
}

and env = {
  enclosing : env option;
  values : (string, t) Hashtbl.t;
}

let is_truthy = function
  | Nil | Bool false -> false
  | _ -> true

let is_equal a b =
  match (a, b) with
  | Nil, Nil -> true
  | Nil, _ | _, Nil -> false
  | Bool x, Bool y -> x = y
  | Number x, Number y -> Float.equal x y
  | String x, String y -> String.equal x y
  | Fun f1, Fun f2 -> f1 == f2
  | Class c1, Class c2 -> c1 == c2
  | Instance i1, Instance i2 -> i1 == i2
  | _ -> false

let stringify_number n =
  (* Emulate Java Double.toString then jlox’s “.0” strip. *)
  let text = string_of_float n in
  let text =
    if String.ends_with ~suffix:"." text then text ^ "0" else text
  in
  if String.ends_with ~suffix:".0" text then
    String.sub text 0 (String.length text - 2)
  else text

let stringify = function
  | Nil -> "nil"
  | Bool b -> if b then "true" else "false"
  | Number n -> stringify_number n
  | String s -> s
  | Fun f ->
      if Option.is_some f.native then "<native fn>"
      else Printf.sprintf "<fn %s>" f.name
  | Class c -> c.name
  | Instance i -> Printf.sprintf "%s instance" i.klass.name

let rec find_method klass name =
  match Hashtbl.find_opt klass.methods name with
  | Some _ as m -> m
  | None -> (
      match klass.superclass with
      | Some super -> find_method super name
      | None -> None)
