# Initial Investigation

This note records the investigation performed before design and implementation
of the OCaml Lox tree-walk interpreter. Findings below are based on reading the
published Lox materials, inspecting the jlox sources and official test suite at
revision `4a840f70f69c6ddd17cfef4f6964f8e1bcd8c3d4` of
[munificent/craftinginterpreters](https://github.com/munificent/craftinginterpreters),
and reviewing Angstrom and Nix/OCaml packaging documentation.

## Repository state

The workspace contained only `README.md` (`# jlox-ocaml`) and an MIT `LICENSE`.
There was no prior interpreter code, build system, or documentation to preserve
beyond those files. The development machine is Ubuntu 24.04 (`x86_64-linux`).
Nix was not preinstalled; a single-user Nix 2.36.0 install was performed to
support the required flake-based environment.

## Lox language (requirements vs jlox choices)

Lox is a dynamically typed, C-like scripting language with:

* Lexical scoping and mutable bindings
* First-class functions and closures
* Classes with methods, constructors (`init`), `this`, single inheritance, and `super`
* Statements: expression, `print`, `var`, blocks, `if`, `while`, `for`, `return`, `fun`, `class`
* Values: `nil`, booleans, numbers (IEEE-754 doubles), strings, functions, classes, instances

Authoritative sources:

* [Crafting Interpreters](https://craftinginterpreters.com/)
* [Appendix I — Lox grammar](https://craftinginterpreters.com/appendix-i.html)
* [A Tree-Walk Interpreter](https://craftinginterpreters.com/a-tree-walk-interpreter.html)

Properties that belong to the *language* (must be preserved for conformance):

* Operator precedence and associativity encoded in the grammar
* Truthiness: only `nil` and `false` are falsey
* Number/string concatenation rules for `+`; arithmetic otherwise requires numbers
* Closure capture of mutable environments (not copied values)
* Method calls bind `this`; `init` returns the instance
* Static resolution of locals (including early binding of captured locals)

Properties that belong to *jlox* specifically (implementation choices, not language):

* Visitor pattern over `Expr`/`Stmt` hierarchies
* Separate `Scanner` then recursive-descent `Parser` classes
* `Map<Expr, Integer>` identity map for resolved local depths
* Java exceptions for parse errors, runtime errors, and `return`
* JVM-dependent NaN equality (the jlox suite skips `test/number/nan_equality.lox`)
* Hard limit of 255 arguments/parameters (present in jlox parser; also enforced for compatibility with the shared suite)

## jlox architecture sketch

jlox pipeline for a source file:

1. `Scanner` → `List<Token>`
2. `Parser` → `List<Stmt>`
3. `Resolver` → fills interpreter local distances; reports static errors
4. `Interpreter` → tree-walk evaluation against mutable `Environment` chains

Approximate size of the final jlox sources: ~2.9k lines of Java across 17 files.
The official suite under `test/` contains 265 `.lox` files. The Dart runner in
`tool/bin/test.dart` interprets inline expectations:

* `// expect: …` — stdout line
* `// Error at …` / `// [line N] Error …` — compile/resolve diagnostics on stderr, exit 65
* `// expect runtime error: …` — first stderr line plus a `[line N]` stack hint, exit 70

The `jlox` suite marks early chapter tests (`test/scanning`, `test/expressions`)
and several VM-limit tests as skipped. That suite is the conformance target for
this project.

## Angstrom

[Angstrom](https://github.com/inhabitedtype/angstrom) is a parser-combinator
library over character/byte streams (`bigstring`), with monadic and applicative
interfaces, unbounded lookahead via `peek_*`, and incremental input support.
It is packaged in nixpkgs as `ocamlPackages.angstrom` (observed 0.16.1).

Implications for this project:

* Angstrom is a natural fit for parsing Lox *source text*.
* It does not provide a first-class token-stream input type. Feeding a separate
  token list through Angstrom would require an encoding layer of little value.
* Line-oriented diagnostics require explicit position tracking; Angstrom does
  not maintain line numbers itself.
* Panic-mode error recovery (jlox `synchronize`) is not built in; multi-error
  reporting must be designed deliberately.

## OCaml libraries and tooling

Planned stack:

| Role | Choice | Rationale |
|------|--------|-----------|
| Build | Dune | Standard OCaml build system; integrates with `buildDunePackage` in nixpkgs |
| Parser | Angstrom | Required; character-level grammar combinators |
| Unit tests | Alcotest | Lightweight, available in nixpkgs, common with Angstrom itself |
| Conformance | Vendored official `.lox` tests + OCaml harness | Avoids a Dart SDK dependency inside the flake while preserving suite semantics |
| Package set | nixpkgs `ocamlPackages` | Single toolchain for `nix develop`, `nix build`, and `nix flake check` |

Deliberately deferred or rejected for the core interpreter:

* Menhir / ocamllex — would compete with the Angstrom requirement
* Jane Street `Base`/`Core` — heavyweight relative to the problem size
* Visitor-style open recursion — replaced by algebraic data types and pattern matching

## Nix flakes

The flake must provide:

* `devShells.default` via `nix develop`
* `packages.default` via `nix build`
* `checks` via `nix flake check`

nixpkgs documents OCaml development under
[wiki.nixos.org/wiki/OCaml](https://wiki.nixos.org/wiki/OCaml) and
`buildDunePackage`. Intended systems: `x86_64-linux`, `aarch64-linux`,
`x86_64-darwin`, `aarch64-darwin`. Only `x86_64-linux` will be marked
*verified* until builds are actually run elsewhere.

## Uncertainties and risks

1. **Diagnostic fidelity.** Conformance tests require exact jlox-style messages
   (`[line N] Error at 'x': …`). An Angstrom-centric front end must still
   surface lexeme and line information comparable to token-based jlox errors.
2. **Error recovery.** Some tests expect multiple compile errors. Recovery
   strategy may diverge from jlox and skip or alter cascaded errors; the suite
   already distinguishes Java vs C cascaded errors in places.
3. **Number printing.** jlox prints integral doubles without a fractional part.
   Mismatched formatting fails many `expect:` tests.
4. **Resolver identity.** jlox keys locals by expression object identity. OCaml
   AST nodes are values; locals must be keyed by stable identifiers (for example
   unique node ids assigned at parse time).
5. **Control-flow non-local exits.** `return` needs a non-local exit from nested
   evaluation. OCaml exceptions are the straightforward analogue of jlox’s
   `Return` exception; algebraic effects would be educational but unnecessary.
6. **NaN equality.** OCaml float equality differs from Java boxed doubles. The
   jlox suite skips `nan_equality.lox`; we should do the same unless we choose
   intentional divergence.
7. **Flake evaluation cost / sandbox.** First `nix build` must fetch an OCaml
   toolchain; network and store setup are environmental prerequisites.

## Conclusion for design

The language target is full jlox-compatible Lox. The architecture should use
OCaml algebraic data types and pattern matching rather than visitors; Angstrom
for syntactic analysis over source text; a separate resolver pass; mutable
environments for Lox’s mutable bindings; and Nix+Dune for reproducibility.
Verification should combine Alcotest unit tests with an OCaml-driven run of the
vendored official suite.
