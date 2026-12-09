# Development Plan

This plan elaborates the sequence in [design-initial.md](design-initial.md).
It is a working plan: significant changes are appended to
[design-revisions.md](design-revisions.md) rather than erased here.

## Why this order

| Milestone | Establishes | Unlocks |
|-----------|-------------|---------|
| M0 Environment | Reproducible toolchain | All builds/tests under Nix |
| M1 Front end (expr + print) | Angstrom patterns, AST shape, diagnostics | Interpreting programs |
| M2 Expression evaluation | Value model, `print`, numeric/string ops | Statement language |
| M3 State | Environments, globals/locals, assignment | Real programs |
| M4 Control flow | Branching and loops | Structured algorithms |
| M5 Functions | Call protocol, closures (dynamic lookup) | Resolver motivation |
| M6 Resolver | Correct lexical semantics + static errors | Classes without scope bugs |
| M7 Classes | Methods, fields, `this`, `init` | Inheritance |
| M8 Inheritance | Superclass chains, `super` | Full jlox suite |
| M9 Conformance + CLI | Suite gate, REPL docs | Claimed completion |
| M10 Educational docs | Reading guide, final report | Project as learning resource |

Book chapter order would introduce the Visitor-heavy AST printer early and delay
Nix setup. Here the environment comes first because every later claim about
builds and tests depends on it. The resolver follows functions (once closures
exist to justify it) but precedes classes (methods amplify scope mistakes).

## Milestone checklist

### M0 — Nix + Dune skeleton

* [x] `flake.nix` / `flake.lock`
* [x] `devShells`, `packages.default`, `checks`
* [x] Dune project compiling a placeholder binary
* [x] ADR for Nix/OCaml packaging
* [x] Document environment setup

### M1 — Parse expressions and print statements

* [ ] `Syntax` ADTs for needed nodes
* [ ] Angstrom grammar for expressions + `print` + program
* [ ] Diagnostic formatting
* [ ] Unit tests for parsing samples

### M2 — Evaluate expressions

* [ ] `Value` + stringify compatible with jlox printing
* [ ] `Eval` for expression subset
* [ ] End-to-end `print` programs

### M3 — Variables and blocks

* [ ] `var`, identifier, assignment
* [ ] Block scopes via `Env`
* [ ] Official tests under `test/variable` (subset without resolver checks)

### M4 — Control flow and logic

* [ ] `if` / `while` / `for` / `and` / `or`
* [ ] Official tests under `if`, `while`, `for`, `logical_operator`

### M5 — Functions

* [ ] `fun`, call, arity checks, `return`, `clock`
* [ ] Closures via environment capture
* [ ] Official `function` / `closure` / `call` tests that do not require resolver static errors

### M6 — Resolver

* [ ] Scope stack, local depths, static errors
* [ ] Wire depths into `Eval`
* [ ] Remaining variable/closure/return top-level tests

### M7–M8 — OOP

* [ ] Class declarations, methods, fields, `this`, `init`
* [ ] Inheritance and `super`
* [ ] Official `class`, `method`, `field`, `constructor`, `this`, `super`, `inheritance` tests

### M9 — Harness and flake check

* [ ] OCaml conformance runner
* [ ] Skip set aligned with jlox
* [ ] `nix flake check` green on verified platform
* [ ] README usage instructions

### M10 — Documentation closure

* [ ] Final architecture
* [ ] Issue records for real problems encountered
* [ ] Reading guide (architectural + historical paths)
* [ ] Known limitations + final report

## Commit policy

Commits should follow milestone boundaries and meaningful substeps (for example
“add environments” separate from “add while loops”). Each commit should leave
the package buildable when practical. Documentation and ADRs land in the same
commit as the decision they record, or immediately adjacent when the decision
precedes code.

## Resume state

M0 complete on x86_64-linux (`nix build`, CLI smoke check). Next step: M1.
