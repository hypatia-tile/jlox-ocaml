(** Compile-time and runtime diagnostic formatting.

    Message shapes follow jlox so the official suite can match stderr. *)

type severity = Compile | Runtime

type t = {
  severity : severity;
  line : int;
  where : string;
  message : string;
}

let compile_at_line ~line message =
  { severity = Compile; line; where = ""; message }

let compile_at ~line ~where message =
  { severity = Compile; line; where; message }

let runtime ~line message =
  { severity = Runtime; line; where = ""; message }

let to_stderr_lines diag =
  match diag.severity with
  | Compile ->
      let where =
        if diag.where = "" then "" else diag.where
      in
      [ Printf.sprintf "[line %d] Error%s: %s" diag.line where diag.message ]
  | Runtime ->
      [ diag.message; Printf.sprintf "[line %d]" diag.line ]

let report_all channel diags =
  List.iter
    (fun d -> List.iter (fun line -> Printf.fprintf channel "%s\n" line) (to_stderr_lines d))
    diags
