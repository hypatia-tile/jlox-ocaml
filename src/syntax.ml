(** Abstract syntax for Lox. *)

type loc = { line : int; lexeme : string }

module Id = struct
  type t = int

  let compare = Int.compare
  let pp fmt id = Format.fprintf fmt "%d" id
end

module Id_map = Map.Make (Id)

type binary_op =
  | Bang_equal
  | Equal_equal
  | Greater
  | Greater_equal
  | Less
  | Less_equal
  | Minus
  | Plus
  | Slash
  | Star

type unary_op = Bang | Minus
type logical_op = And | Or

type expr =
  | Assign of { id : Id.t; name : loc; value : expr }
  | Binary of { id : Id.t; left : expr; op : binary_op; op_loc : loc; right : expr }
  | Call of { id : Id.t; callee : expr; paren : loc; arguments : expr list }
  | Get of { id : Id.t; object_ : expr; name : loc }
  | Grouping of { id : Id.t; expression : expr }
  | Literal of { id : Id.t; value : literal }
  | Logical of { id : Id.t; left : expr; op : logical_op; right : expr }
  | Set of { id : Id.t; object_ : expr; name : loc; value : expr }
  | Super of { id : Id.t; keyword : loc; method_ : loc }
  | This of { id : Id.t; keyword : loc }
  | Unary of { id : Id.t; op : unary_op; op_loc : loc; right : expr }
  | Variable of { id : Id.t; name : loc }

and literal = LNil | LBool of bool | LNumber of float | LString of string

type stmt =
  | Block of stmt list
  | Class of {
      name : loc;
      superclass : expr option; (* Variable expr *)
      methods : function_decl list;
    }
  | Expression of expr
  | Function of function_decl
  | If of { condition : expr; then_branch : stmt; else_branch : stmt option }
  | Print of expr
  | Return of { keyword : loc; value : expr option }
  | Var of { name : loc; initializer_ : expr option }
  | While of { condition : expr; body : stmt }

and function_decl = { name : loc; params : loc list; body : stmt list }

type program = stmt list

let expr_id = function
  | Assign { id; _ }
  | Binary { id; _ }
  | Call { id; _ }
  | Get { id; _ }
  | Grouping { id; _ }
  | Literal { id; _ }
  | Logical { id; _ }
  | Set { id; _ }
  | Super { id; _ }
  | This { id; _ }
  | Unary { id; _ }
  | Variable { id; _ } ->
      id
