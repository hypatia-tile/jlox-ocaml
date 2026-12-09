# ADR 0001: Algebraic AST and pattern matching instead of the Visitor pattern

* Status: Accepted
* Date: 2026-12-09
* Related: [design-initial.md](../design-initial.md), modules `Syntax`, `Eval`, `Resolve`

## Context

jlox represents expressions and statements as Java class hierarchies and operates
on them with the Visitor pattern. The project requires an idiomatic OCaml
implementation and explicitly forbids reproducing that Visitor structure.

## Decision

Represent the abstract syntax as OCaml algebraic data types. Implement
interpretation and resolution as recursive functions that pattern-match on those
variants.

## Alternatives considered

1. **Port the Visitor pattern** with first-class modules or objects — rejected as
   a mechanical Java translation that fights OCaml’s natural exhaustiveness
   checking.
2. **Open recursive “folds” / catamorphisms as the sole interface** — useful
   later if many independent AST passes appear; currently only two major passes
   (resolve, eval) exist, so a general fold would be speculative abstraction.
3. **Algebraic data types + direct recursion (selected)** — matches OCaml practice
   and keeps passes readable.

## Consequences

* Adding a syntax form requires updating every match; the compiler helps via
  non-exhaustive pattern warnings when enabled.
* Reading the code maps cleanly to language semantics without visitor boilerplate.
* Cross-reference to jlox requires conceptual translation (visit method → match
  arm).

## Revisit when

A third or fourth independent AST pass appears and duplication becomes costly;
then consider a shared fold while keeping the ADT.
