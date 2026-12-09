# Reading Guide

Two complementary paths for studying this project. Steps are expanded as
milestones complete; early commits still repay reading for process context.

## Architectural path (understand the finished system)

1. [investigation.md](investigation.md) — what Lox and jlox require
2. [architecture.md](architecture.md) — module map and invariants
3. ADRs 0001–0004 — foundational decisions
4. `src/syntax.ml` / `src/parse.ml` — AST and Angstrom front end *(when present)*
5. `src/resolve.ml` / `src/eval.ml` / `src/env.ml` / `src/value.ml`
6. [testing.md](testing.md) and conformance results
7. [limitations.md](limitations.md)

## Historical path (understand how it evolved)

1. Initial documentation commit(s) — design hypotheses
2. Nix/Dune bootstrap — why environment preceded features
3. Expression parsing and evaluation commits
4. State and control-flow commits
5. Functions, then resolver (note plan vs [design-revisions.md](design-revisions.md))
6. Classes and inheritance
7. Conformance harness and final report

Detailed step questions are filled in once the corresponding code exists; see
the final revision of this guide at project completion.
