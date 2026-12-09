# Initial Design

Status: working hypothesis established after [investigation](investigation.md).
This document freezes the *starting* plan. Later revisions are recorded under
[design-revisions.md](design-revisions.md). Final architecture is described in
[architecture.md](architecture.md) once implementation stabilizes.

## Scope and completion criteria

**In scope**

* Complete Lox language semantics as exercised by the official `jlox` test suite
* Tree-walk interpreter in OCaml
* Angstrom-based front end
* CLI: `lox [script]` and interactive REPL
* Nix flake: `develop`, `build`, `check`
* Educational documentation, ADRs, issue records, reading guide

**Out of scope**

* Bytecode VM / clox parity beyond shared language semantics
* Performance optimization beyond clarity
* Language extensions beyond Lox

**Completion** follows the project brief: implemented features, executable
programs, reproducible Nix environment, verified checks, documented decisions
and limitations, incremental Git history, and a reading guide.

## Architecture (proposed)

```
source text
    │
    ▼
┌────────────┐
│   Parse    │  Angstrom combinators (lexeme + grammar)
└─────┬──────┘
      │  Syntax.program  (stmts with stable node ids)
      ▼
┌────────────┐
│  Resolve   │  lexical scopes → depth map for locals
└─────┬──────┘
      │
      ▼
┌────────────┐
│    Eval    │  tree-walk; mutable Env; runtime Value
└────────────┘
```

### Module boundaries

| Module | Responsibility |
|--------|----------------|
| `Syntax` | Expression and statement ADTs; locations; node ids |
| `Parse` | Angstrom parsers; public `parse : string -> (program, diagnostics)` |
| `Value` | Runtime values; callable interface; class/instance representation |
| `Env` | Nested mutable environments |
| `Resolve` | Scope analysis; static errors; local depth table |
| `Eval` | Interpretation; runtime errors; `print` / native `clock` |
| `Diagnostic` | Error formatting compatible with the jlox suite |
| `Driver` | Run pipeline for a source string; REPL; exit codes |
| `Main` | CLI entrypoint |

No Visitor interfaces. Evaluation and resolution are recursive functions over
variants.

### Internal representations (initial)

* **AST:** OCaml variants. Each expression node carries a unique `id` for the
  resolver’s depth map (`id -> depth`), replacing Java object identity.
* **Values:** `Nil | Bool of bool | Number of float | String of string | Fun of function_ | Class of class_ | Instance of instance`
* **Environments:** mutable map from name to `value ref` (or equivalent), chained
  via parent pointer. Mutation updates the binding cell in place so closures
  observe later assignments.
* **Functions:** closure over the defining environment; arity; body parameters.
* **Classes:** name, optional superclass, method table. Instances hold a mutable
  field map and a class reference.

### Effects and errors

* **Diagnostics (compile/resolve):** accumulated and reported; pipeline stops
  before evaluation when any exist. Exit code 65 for files.
* **Runtime errors:** reported to stderr with message and `[line N]`; exit 70.
* **`return`:** implemented with a private exception carrying the return value
  (direct analogue of jlox, and appropriate for non-local exit in a tree-walk).

### Parser strategy

Angstrom combinators parse source characters. Lexical rules (`identifier`,
`number`, `string`, punctuation, keyword dispatch) are reusable parsers composed
into the syntactic grammar. Comments and whitespace are skipped by a `lexeme`
combinator. This differs from jlox’s explicit `Scanner` class but satisfies the
Angstrom requirement idiomatically and keeps a single front-end phase.

### Name resolution

A dedicated `Resolve` pass mirrors jlox chapter “Resolving and Binding”:

* Track scopes as a stack of maps
* Declare/define locals; detect read-in-initializer and duplicate bindings
* Resolve variable and assignment expressions to stack depths
* Enforce `return` / `this` / `super` usage constraints
* Resolve `super` method accesses

## Development sequence

Ordered by dependency, uncertainty reduction, and early verification—not by book
chapter order alone.

1. **Reproducible environment** — flake, Dune skeleton, trivial package build.
   Unlocks all later verification inside Nix.
2. **Syntax + Parse for expressions and print statements** — establish Angstrom
   patterns, diagnostics, and number printing.
3. **Eval of expressions / print** — end-to-end path for the calculator subset.
4. **Variables, blocks, assignment** — environments and mutability.
5. **Control flow** — `if`, `while`, desugared `for`, logical operators.
6. **Functions, closures, native `clock`** — first-class functions.
7. **Resolver** — correct lexical capture and static errors.
8. **Classes, methods, `this`, initializers**
9. **Inheritance and `super`**
10. **REPL/CLI polish + conformance harness** — wire official suite into
    `nix flake check`.
11. **Documentation pass** — final architecture, reading guide, limitations,
    final report.

Milestones 2–5 intentionally precede the resolver: many behaviors are testable
with dynamic scope lookup first, then hardened by resolution. Milestone 7 is
placed before classes because methods reuse closure and resolver machinery.

## Verification strategy (initial)

1. **Alcotest unit tests** for parsers, environments, and value operations.
2. **Conformance tests:** vendored official `test/**/*.lox` files, executed by
   an OCaml harness that understands `expect` / `Error` / `expect runtime error`
   annotations and exit codes 0 / 65 / 70.
3. **Suite selection:** mirror the official `jlox` skip set (scanning and
   expression-chapter tests, VM limit tests, `nan_equality.lox`).
4. **Nix:** `checks.tests` runs unit + conformance; `nix flake check` is the
   gate.
5. **Honesty rule:** failing expectations are reported; expected results are not
   silently rewritten to hide defects.

## Assumptions

* Matching jlox surface diagnostics and exit codes is part of “complete Lox”
  for this educational project because the shared suite encodes them.
* OCaml exceptions for `return` are acceptable and preferred over effect systems
  for clarity and parity with the reference control-flow model.
* Apple Silicon / macOS builds are intended via nixpkgs but not claimed verified
  until exercised.
* Vendoring the official tests under `vendor/` with attribution is preferable to
  fetching them during every check.

## Open questions

* How closely multi-error recovery will match jlox cascaded errors after
  Angstrom-oriented parsing.
* Whether expression node ids should be integers assigned by a counter during
  parse, or another stable scheme.
* REPL multi-statement behavior details beyond what the book describes (file
  mode is the conformance focus).
