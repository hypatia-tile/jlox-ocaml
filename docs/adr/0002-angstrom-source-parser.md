# ADR 0002: Angstrom parser over source text

* Status: Superseded by [ADR 0006](0006-angstrom-lexer-recursive-descent-parser.md)
* Date: 2026-12-09
* Related: [investigation.md](../investigation.md), module `Parse`

## Context

The project requires Angstrom as the parser combinator library. jlox splits
lexical analysis (`Scanner`) from recursive-descent parsing (`Parser`) over a
token list. Angstrom’s public API consumes character/byte streams, not token
values.

## Decision

Implement syntactic analysis with Angstrom combinators directly on the source
string. Lexical notions (identifiers, numbers, strings, punctuation, comments,
whitespace) are ordinary Angstrom parsers composed through a `lexeme` helper.
There is no separate scanner module producing a token list as an intermediate
public IR.

## Alternatives considered

1. **Hand-written scanner + Angstrom over an encoded token stream** — preserves
   jlox’s phase split but invents a brittle encoding; not idiomatic Angstrom use.
2. **Hand-written scanner + hand-written recursive descent** — idiomatic for
   token streams, but would leave Angstrom unused or relegated to a tokeniser
   fig leaf.
3. **Angstrom source parsers (selected)** — matches the library’s design and the
   requirement; diverges from jlox’s module split while preserving the grammar.

## Consequences

* Position/line tracking and jlox-like `Error at 'lexeme'` messages must be
  implemented explicitly in the parser layer.
* Panic-mode recovery differs mechanically from jlox’s token `synchronize`.
* Educational docs must distinguish Lox grammar from jlox’s Scanner/Parser
  packaging.

## Revisit when

Diagnostic or recovery fidelity against the official suite proves inadequate; a
hybrid (Angstrom lexer producing tokens + recursive descent) could then be
justified as a superseding ADR.
