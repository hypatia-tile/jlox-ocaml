# Initial Architecture

Companion to [design-initial.md](design-initial.md). This describes the
*proposed* structure before substantial implementation. The living description
of the implemented system is [architecture.md](architecture.md).

## Pipeline

```
┌──────────┐   string    ┌──────────┐  Syntax.t   ┌──────────┐  depths   ┌──────────┐
│  source  │ ─────────▶ │  Parse   │ ─────────▶ │ Resolve  │ ───────▶ │   Eval   │
└──────────┘            └──────────┘             └──────────┘           └──────────┘
                             │                         │                     │
                             ▼                         ▼                     ▼
                        diagnostics              diagnostics            stdout/stderr
```

`Driver` owns the orchestration: parse → (stop on errors) → resolve → (stop) →
evaluate → map failures to process exit codes (64 usage, 65 compile, 70 runtime)
consistent with jlox / sysexits-style codes used by the book.

## Component responsibilities

### Parse

* Input: full source string
* Output: list of statements with source locations and unique expression ids
* Technology: Angstrom combinators
* Must skip whitespace and both comment forms (`//`, `/* */` is not in Lox;
  only `//` line comments per the book)
* Keywords reserved via identifier classification after matching the identifier
  pattern

### Resolve

* Input: program AST + empty depth table
* Output: filled `int Syntax.Id.Map.t` (expression id → distance) or diagnostics
* Walks declarations similarly to jlox’s `Resolver`
* Does not execute code

### Eval

* Interprets statements and expressions
* Looks up locals via resolved depths when present; falls back to globals
* Mutates environment cells and instance fields
* Provides native `clock` in the global environment

### Value / Env / Diagnostic

Support modules with narrow interfaces so evaluation does not reach into parser
internals and the parser does not know about runtime values.

## Information flow

* **Forward:** source → AST → depths → values/effects
* **Errors:** each phase reports through `Diagnostic`; the driver aggregates
* **Identity:** expression `id` values flow from Parse into Resolve and Eval so
  the depth table remains meaningful after the parser returns

## Invariants (intended)

1. Every variable expression and assignment target that refers to a local has a
   depth entry after successful resolution.
2. Environment chains for closures retain the defining environment, not a copy
   of values.
3. `this` / `super` resolution errors are static (resolver), not deferred to
   runtime, matching jlox.
4. Runtime type errors produce `RuntimeError` diagnostics without uncaught
   OCaml exceptions escaping the driver (except the internal `Return` control
   exception, which is always caught at function boundaries).

## Trade-offs accepted up front

* Single-phase Angstrom front end vs jlox’s Scanner/Parser split: better fit for
  combinators; more work for jlox-identical panic recovery.
* Exceptions for `return`: simple and local; not referentially transparent.
* Mutable environments: match Lox semantics directly; require discipline around
  sharing.
