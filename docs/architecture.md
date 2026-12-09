# Architecture

Living description of the **implemented** system. The pre-implementation proposal
is preserved in [architecture-initial.md](architecture-initial.md).

## Pipeline

```
source string
     │
     ▼
┌─────────┐  Angstrom   ┌──────────┐
│  Scan   │ ──────────▶ │  tokens  │
└─────────┘             └────┬─────┘
                             │
                             ▼
                      ┌────────────┐
                      │   Parse   │  recursive descent → Syntax.program
                      └─────┬──────┘
                            │
                            ▼
                      ┌────────────┐
                      │  Resolve  │  id → depth map + static diagnostics
                      └─────┬──────┘
                            │
                            ▼
                      ┌────────────┐
                      │   Eval    │  tree-walk; Env; Value
                      └────────────┘
```

`Driver.run_isolated` runs this pipeline with a fresh interpreter (file mode).
`Driver.run` reuses a process-global interpreter (REPL globals).

Exit codes match jlox: 64 usage, 65 compile/resolve, 70 runtime.

## Modules

| Module | Role |
|--------|------|
| `Token` / `Scan` | Lexical analysis via Angstrom ([ADR 0006](adr/0006-angstrom-lexer-recursive-descent-parser.md)) |
| `Syntax` | Algebraic AST with expression ids ([ADR 0001](adr/0001-ocaml-algebraic-ast-no-visitor.md), [0005](adr/0005-expression-node-ids.md)) |
| `Parse` | Recursive descent; panic-mode `synchronize` |
| `Resolve` | Lexical scopes; locals map; `this`/`super`/`return` static checks |
| `Value` / `Env` | Runtime values and mutable nested environments |
| `Eval` | Interpretation; `Return` exception; classes/methods/inheritance |
| `Diagnostic` | jlox-shaped stderr formatting |
| `Driver` / `Main` | Orchestration and CLI |
| `conformance` | Official suite harness ([ADR 0004](adr/0004-conformance-harness-in-ocaml.md)) |

## Information flow

* Parse assigns monotonically increasing expression `id`s.
* Resolve records depths only for locals (and `this`/`super` bindings).
* Eval uses depths when present; otherwise reads/writes globals.
* Closures capture the defining `Env` by reference so later assignments are visible.
* Methods bind `this` by creating a child environment when the method is accessed.

## Invariants

1. After a successful resolve, every local variable use/assign has a depth entry.
2. `init` methods always yield the instance, even on early `return`.
3. Runtime errors never escape `Eval.interpret` as OCaml exceptions (except the
   internal `Return`, caught at function boundaries).
4. Number lexemes never absorb a trailing `.` without fractional digits
   ([issue 001](issues/001-number-dot-backtracking.md)).

## Divergence from the initial proposal

* Front end is **Scan (Angstrom) + Parse (recursive descent)** rather than a
  scannerless Angstrom grammar ([design-revisions.md](design-revisions.md)).
* Otherwise the module map matches the initial plan: no Visitor, dedicated
  resolver, mutable environments, exception-based `return`.

## State and effects

* Environments and instance fields are mutable hash tables.
* stdout is accumulated in a buffer during `interpret` then printed by `Main`.
* The REPL keeps one interpreter; each file invocation creates a new one.
