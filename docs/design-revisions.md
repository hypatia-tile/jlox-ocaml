# Design Revisions

Significant changes to the initial design or development plan are recorded here
so readers can compare intent with what actually happened. Routine progress is
not listed; see Git history and [development-plan.md](development-plan.md) for
milestone status.

## Revision log

### 2026-12-09 — Front-end split (ADR 0006)

**Change:** Prefer Angstrom tokenization plus recursive-descent parsing over a
scannerless Angstrom grammar (ADR 0002).

**Motivation:** jlox-compatible diagnostics and panic-mode recovery map cleanly
onto an explicit token stream; Angstrom remains the combinator library for
lexing.

**Impact on plan:** M1 delivers `Scan` + `Parse` together rather than a single
`Parse` module over characters. Later milestones unchanged.
