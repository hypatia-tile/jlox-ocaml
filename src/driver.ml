(** Orchestrates parse → resolve → evaluate for a source string. *)

type run_result = {
  stdout : string;
  diagnostics : Diagnostic.t list;
  runtime_error : bool;
}

let run (_source : string) : run_result =
  (* Placeholder until the pipeline is implemented. *)
  {
    stdout = "";
    diagnostics =
      [
        Diagnostic.compile_at_line ~line:1
          "Interpreter pipeline not implemented yet";
      ];
    runtime_error = false;
  }
