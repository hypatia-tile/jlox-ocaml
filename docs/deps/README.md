# Dependency Learning Guides

These guides teach the project’s significant dependencies **on their own terms**,
then map each abstraction onto the Lox interpreter. They are not API catalogues.
Prefer the linked official documentation for exhaustive signatures.

## Significant dependencies

| Dependency | Role in this project | Guide |
|------------|----------------------|-------|
| **Angstrom** | Character-stream parser combinators used by `Scan` | [angstrom.md](angstrom.md) |
| **Dune** | OCaml build system for libraries, executables, tests | [dune.md](dune.md) |
| **Nix flakes** | Reproducible toolchain, package, and checks | [nix-flakes.md](nix-flakes.md) |
| **Alcotest** | Lightweight unit-test runner for component checks | [alcotest.md](alcotest.md) |

OCaml itself and the standard library are assumed background. The Unix module is
used only for `clock` and process spawning in the conformance harness; it is not
treated as a conceptual dependency here.

## Recommended learning sequence

Study dependencies in this order. Each step unlocks the next without requiring
the full interpreter.

1. **Angstrom (core model)** — [angstrom.md](angstrom.md) steps 1–4  
   Understand `'a t`, sequencing, choice, and backtracking with the standalone
   demos under `examples/learning/angstrom/`.  
   *Why first:* Lexing is the only place the interpreter’s language front end
   depends on a third-party combinatorial library.

2. **Angstrom pitfalls that matter here** — [angstrom.md](angstrom.md) steps 5–6  
   Especially `option` / failed alternatives restoring input, and why that
   governs `123.` vs `123.4`. Cross-read
   [issue 001](../issues/001-number-dot-backtracking.md).

3. **Dune mental model** — [dune.md](dune.md)  
   Libraries vs executables, `modules`, `dune runtest`. Needed before editing
   the package layout confidently.

4. **Nix flakes + `ocamlPackages`** — [nix-flakes.md](nix-flakes.md)  
   How the pinned compiler and Angstrom reach both `nix develop` and
   `nix build`. Read after Dune so `buildDunePackage` is not mysterious.

5. **Alcotest** — [alcotest.md](alcotest.md)  
   Smallest surface area; useful once you want regression tests that are not
   full `.lox` programs.

6. **Return to the interpreter** — [../reading-guide.md](../reading-guide.md)
   architectural path, starting at the front end (`Scan` / `Parse`).

## Executable examples

Minimal demos live under `examples/learning/`. They depend only on the named
library (plus Dune), not on `lox_lib`.

```bash
nix develop
dune exec -- examples/learning/angstrom/backtracking.exe
dune exec -- examples/learning/angstrom/numbers.exe
dune exec -- examples/learning/alcotest/demo.exe
```

## Related project documents

* [ADR 0003](../adr/0003-nix-flakes-dune.md) — why Nix + Dune
* [ADR 0006](../adr/0006-angstrom-lexer-recursive-descent-parser.md) — why Angstrom
  is a lexer here rather than a full grammar parser
* [environment.md](../environment.md) — operational setup
* [testing.md](../testing.md) — how Alcotest relates to conformance
