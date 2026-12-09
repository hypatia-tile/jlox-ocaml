# ADR 0005: Stable expression node ids for local resolution

* Status: Accepted
* Date: 2026-12-09
* Depends on: ADR 0001
* Related: `Syntax`, `Resolve`, `Eval`

## Context

jlox stores resolved local depths in a `Map<Expr, Integer>` keyed by Java object
identity. OCaml AST nodes are immutable values without inherent identity, so the
same structural expression could not be looked up after the resolver returns.

## Decision

Assign each resolvable expression node a unique integer `id` at parse time.
The resolver produces an `id -> depth` map. The evaluator consults that map for
variable, assign, this, and super expressions.

## Alternatives considered

1. **Physical identity via `Obj.magic` / mutable boxes** — brittle and unidiomatic.
2. **Thread depths into AST by rewriting nodes** — possible but couples resolve to
   a second AST type or pervasive option fields.
3. **Parse-time ids (selected)** — small, explicit, easy to explain.

## Consequences

* Parser owns an id counter.
* Ids must be unique within a program (including REPL line, treated as a program).
* Equality of AST nodes is structural and ignores the need for resolver keys.

## Revisit when

A typed intermediate representation replaces the raw AST.
