# Known Limitations

## Platform verification

| System | Status |
|--------|--------|
| `x86_64-linux` | Verified (`nix build`, `nix flake check`, conformance 239/239) |
| `aarch64-linux` | Intended via nixpkgs; not executed in this project |
| `x86_64-darwin` | Intended via nixpkgs; not executed in this project |
| `aarch64-darwin` | Intended via nixpkgs; not executed in this project |

## Language / suite

* `test/number/nan_equality.lox` is skipped, matching jlox (Java boxed-double NaN
  equality quirk). OCaml `Float.equal` is also not a substitute for a defined
  Lox NaN policy beyond what the suite covers.
* Scanning-only and expression-chapter tests are skipped as in jlox (they target
  intermediate book tooling, not the final interpreter).
* VM limit tests under `test/limit/` are skipped (clox-specific).

## Implementation notes

* Panic-mode recovery may still differ from jlox on some cascaded multi-error
  programs; the jlox suite’s Java-specific cascaded expectations are what we
  match when present.
* REPL multi-line declarations are line-oriented (one `run` per line), as in
  jlox’s prompt loop.
