# Reading Guide

Two complementary paths. Prefer the architectural path to understand the finished
system; prefer the historical path to understand how decisions evolved.

## Dependency path (libraries on their own terms)

Before or alongside the architectural path, study third-party tools with
[docs/deps/README.md](deps/README.md). Recommended order: **Angstrom → Dune →
Nix flakes → Alcotest**, using the standalone demos under `examples/learning/`.

## Architectural path

### 1. Language and goals

* **Objective:** Understand what “complete Lox” means here.
* **Read:** [investigation.md](investigation.md), Lox
  [Appendix I](https://craftinginterpreters.com/appendix-i.html)
* **Check yourself:** Which behaviors are language requirements vs jlox
  implementation accidents? Why is the Visitor pattern rejected?

### 2. Architecture map

* **Objective:** See the pipeline and module responsibilities.
* **Read:** [architecture.md](architecture.md), ADRs
  [0001](adr/0001-ocaml-algebraic-ast-no-visitor.md),
  [0005](adr/0005-expression-node-ids.md),
  [0006](adr/0006-angstrom-lexer-recursive-descent-parser.md)
* **Code:** `src/driver.ml`
* **Check yourself:** Where do expression ids originate, and which phases consume
  them?

### 3. Front end

* **Objective:** Connect Angstrom lexing to recursive-descent parsing.
* **Read:** [deps/angstrom.md](deps/angstrom.md); ADR 0006;
  [issue 001](issues/001-number-dot-backtracking.md)
* **Code:** `src/scan.ml`, `src/parse.ml`, `src/syntax.ml`
* **Check yourself:** Why must `123.` not be a single number token? How does
  panic-mode `synchronize` interact with the diagnostic list?

### 4. Resolution and environments

* **Objective:** Explain lexical scoping and mutable bindings.
* **Code:** `src/resolve.ml`, `src/env.ml`
* **Concepts:** closure capture by environment reference; declare/define split;
  `this`/`super` scopes
* **Check yourself:** How does assigning through a closure update the correct
  cell? What static error does “read local in initializer” correspond to in the
  scope table?

### 5. Evaluation and classes

* **Objective:** Trace runtime values through calls, methods, and inheritance.
* **Code:** `src/value.ml`, `src/eval.ml`
* **Check yourself:** How does `init` ensure the instance is returned? How is
  `super.method` resolved using the locals distance map?

### 6. Verification

* **Read:** [testing.md](testing.md), [limitations.md](limitations.md)
* **Code:** `src/conformance.ml`, `test/unit/`
* **Check yourself:** Which suite entries are skipped and why?

## Historical path

1. **Investigation and design commits** — hypotheses before code
   (`docs/design-initial.md`, ADRs 0001–0004).
2. **Nix/Dune bootstrap** — why environment precedes features
   ([environment.md](environment.md), ADR 0003).
3. **Front end + runtime implementation** — ADTs, Scan/Parse, Eval/Resolve.
4. **ADR 0006 revision** — scannerless plan superseded
   ([design-revisions.md](design-revisions.md)).
5. **Conformance green** — issue 001 discovered and fixed under suite pressure.
6. **Documentation closure** — architecture, reading guide, final report.

### Plan vs reality

The milestone order (environment → expressions → state → functions → resolver →
classes → harness) was largely followed, except the front-end design shifted from
scannerless Angstrom to Angstrom lexer + recursive descent once diagnostic
fidelity demanded a token stream.
