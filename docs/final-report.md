# Final Report

## Summary

This repository delivers a jlox-compatible Lox tree-walk interpreter in OCaml,
with Angstrom-based lexical analysis, recursive-descent parsing, a resolver
pass, Nix flake packaging, and an OCaml harness for the official Crafting
Interpreters test suite.

## Implementation

* **Language:** Full Lox surface covered by the official `jlox` suite (functions,
  closures, classes, inheritance, `this`/`super`, resolver static checks).
* **CLI:** `lox [script]` and REPL; exit codes 64/65/70 as in jlox.
* **Front end:** Angstrom scanner + recursive-descent parser (ADR 0006).
* **Runtime:** Algebraic values, mutable environments, exception-based `return`.

## Verification (x86_64-linux)

| Check | Result |
|-------|--------|
| `nix build` | Success |
| `nix flake check` (build, cli-smoke, conformance) | Success when run on this host |
| Official suite via `lox-conformance` | **239 passed, 0 failed** |
| Alcotest unit tests | Scanner trailing-dot cases; value stringify/truthiness |

Platforms other than `x86_64-linux` are expressed in the flake but not executed
here ([limitations.md](limitations.md)).

## Significant decisions

* ADTs instead of Visitor (ADR 0001)
* Expression ids for resolver maps (ADR 0005)
* Angstrom lexer + RD parser superseding scannerless Angstrom (ADR 0006)
* Nix flakes + `buildDunePackage` (ADR 0003)
* OCaml conformance harness over vendored tests (ADR 0004)

## Deviations from the initial plan

* Front-end packaging changed (see [design-revisions.md](design-revisions.md)).
* Implementation compressed several early milestones into a cohesive front-end
  and runtime once the environment existed; educational history is preserved via
  ADRs, issues, and documentation rather than one commit per book chapter.

## Remaining limitations

Documented in [limitations.md](limitations.md): unverified non-Linux hosts; NaN
equality skipped with jlox; chapter/VM suite subsets skipped.

## How to study further

Use [reading-guide.md](reading-guide.md). External anchors:
[Crafting Interpreters](https://craftinginterpreters.com/),
[Angstrom](https://github.com/inhabitedtype/angstrom),
[Nix flakes](https://nix.dev/manual/nix/stable/command-ref/new-cli/nix3-flake.html).
