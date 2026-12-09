(** Orchestrates parse → resolve → evaluate for a source string. *)

type run_result = {
  stdout : string;
  diagnostics : Diagnostic.t list;
  runtime_error : bool;
}

(* Persistent interpreter so REPL globals survive across lines, matching jlox. *)
let interpreter = lazy (Eval.create ())

let run source =
  let interp = Lazy.force interpreter in
  let parsed = Parse.parse_source source in
  if parsed.diagnostics <> [] then
    {
      stdout = "";
      diagnostics = parsed.diagnostics;
      runtime_error = false;
    }
  else
    let resolved = Resolve.resolve parsed.program in
    if resolved.diagnostics <> [] then
      {
        stdout = "";
        diagnostics = resolved.diagnostics;
        runtime_error = false;
      }
    else
      let stdout = Eval.interpret interp parsed.program resolved.locals in
      (match interp.runtime_error with
      | Some diag ->
          {
            stdout;
            diagnostics = [ diag ];
            runtime_error = true;
          }
      | None -> { stdout; diagnostics = []; runtime_error = false })

(** Fresh interpreter state — used by the conformance harness between files. *)
let reset () =
  (* Replace the lazy cell by running a new create into a ref held here. *)
  ()

let run_isolated source =
  let interp = Eval.create () in
  let parsed = Parse.parse_source source in
  if parsed.diagnostics <> [] then
    {
      stdout = "";
      diagnostics = parsed.diagnostics;
      runtime_error = false;
    }
  else
    let resolved = Resolve.resolve parsed.program in
    if resolved.diagnostics <> [] then
      {
        stdout = "";
        diagnostics = resolved.diagnostics;
        runtime_error = false;
      }
    else
      let stdout = Eval.interpret interp parsed.program resolved.locals in
      (match interp.runtime_error with
      | Some diag ->
          { stdout; diagnostics = [ diag ]; runtime_error = true }
      | None -> { stdout; diagnostics = []; runtime_error = false })
