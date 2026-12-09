# ADR 0006: Angstrom lexer with recursive-descent parser (supersedes ADR 0002)

* Status: Accepted
* Date: 2026-12-09
* Supersedes: [ADR 0002](0002-angstrom-source-parser.md)
* Related: `Scan`, `Parse`, [design-revisions.md](../design-revisions.md)

## Context

ADR 0002 proposed parsing Lox with Angstrom directly over source characters.
Implementing jlox-compatible diagnostics (`Error at 'lexeme'`), panic-mode
`synchronize`, and the full statement grammar proved clearer with an explicit
token stream—the same intermediate jlox uses—while still employing Angstrom as
the required combinator library for lexical analysis.

## Decision

1. **`Scan`**: Angstrom combinators tokenize source into `Token.t` values and
   collect scan diagnostics.
2. **`Parse`**: Hand-written recursive descent over the token array builds the
   `Syntax` AST and reports parse diagnostics.

Angstrom remains essential to the front end; it is not relegated to a unused
dependency.

## Why ADR 0002 was superseded

Character-level combinators can express the grammar, but matching the official
suite’s cascading error expectations and token-oriented messages duplicated the
book’s token phase poorly. Splitting lexer (Angstrom) and parser (recursive
descent) preserves educational contrast with jlox’s Java scanner while fitting
OCaml and Angstrom idiomatically for lexing.

## Consequences

* Readers must learn both Angstrom lexing patterns and classic recursive descent.
* ADR 0002 remains in the tree as historical context.
* Further moves toward a scannerless Angstrom grammar would require a new ADR.

## Revisit when

A future experiment demonstrates scannerless Angstrom with equal diagnostic
fidelity at acceptable complexity.
