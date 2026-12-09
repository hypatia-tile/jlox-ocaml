# Learning Guide: Alcotest

Alcotest is a small unit-testing library used for **component-level** checks
(scanner edge cases, value printing). Language conformance uses the separate
OCaml harness over vendored `.lox` files ([testing.md](../testing.md),
[ADR 0004](../adr/0004-conformance-harness-in-ocaml.md)).

## Problem domain

Verifying pure-ish functions and invariants without spinning up a full
application. Unit tests need: a way to compare expected vs actual values, clear
failure output, and a runner that exits non-zero on failure (for CI/Nix).

Authoritative docs:

* [Alcotest module (ocaml.org)](https://ocaml.org/p/alcotest/latest/doc/alcotest/Alcotest/index.html)
* [README / examples](https://ocaml.org/p/alcotest/latest/doc/README.html)
* [mirage/alcotest](https://github.com/mirage/alcotest)

## Design philosophy

* **Explicit checks:** tests call `Alcotest.check` (or `fail`) rather than
  returning booleans that a framework interprets silently.
* **Testables:** comparison and pretty-printing are paired in a `'a testable`
  value (`string`, `int`, `bool`, or custom).
* **Grouped cases:** a suite is a list of named groups, each a list of
  `test_case` entries with a speed tag (`` `Quick `` / `` `Slow ``).
* **Quiet success, loud failure:** passing runs stay compact; failures show
  expected vs actual.

Alcotest does not replace property-based testing or golden-file harnesses; it
is intentionally minimal.

## Central abstractions

| Abstraction | Type / API | Role |
|-------------|------------|------|
| Testable | `'a testable` | Equality + formatting for a type |
| Check | `check testable msg expected actual` | Assert equality; fail the case on mismatch |
| Test case | `test_case name speed (unit -> unit)` | One executable example |
| Suite group | `string * test_case list` | Named bundle (filterable on CLI) |
| Runner | `run suite_name groups` | Execute; exit 0/1 by default |

Speed levels: `` `Quick `` always runs; `` `Slow `` can be skipped with `-q`
([docs](https://ocaml.org/p/alcotest/latest/doc/alcotest/Alcotest/index.html)).

## How operations compose

```ocaml
let test_add () =
  Alcotest.(check int) "sum" 4 (2 + 2)

let () =
  Alcotest.run "demo"
    [ ("arithmetic", [ Alcotest.test_case "adds" `Quick test_add ]) ]
```

Composition is ordinary OCaml: helpers build values; checks assert; `run`
aggregates. Dune’s `(tests …)` stanza builds a binary and attaches it to
`@runtest` so `dune runtest` / Nix `doCheck` invoke the same suite.

## Properties and pitfalls

1. **Expected first, actual second** in `check`—swapping them confuses failure
   messages.
2. **`check` fails the whole case immediately** on mismatch (no soft asserts).
3. **Structural equality defaults** may be wrong for floats, sets, or abstract
   types—supply a custom `testable` when needed. This project mostly checks
   strings/bools/ints.
4. **Not for process-level Lox scripts.** Exit codes, stdout, and stderr of the
   interpreter are the conformance harness’s job.
5. **Requires linkage:** the test stanza must list `alcotest` in `(libraries …)`.

## Mapping onto this interpreter

| Need | Alcotest use |
|------|----------------|
| Regress issue 001 (`123.` tokens) | `test/unit/test_scan.ml` |
| jlox-like number/`nil` printing | `test/unit/test_value.ml` |
| Truthiness rules | `test_value.ml` |
| Full language matrix | *not* Alcotest—`lox-conformance` |

Alcotest guards **library invariants** that are awkward to encode as `.lox`
expectations (token sequences). Conformance guards **language observables**.

## Why these APIs

* **`Alcotest.(check string)`** local open keeps testables short.
* **`` `Quick ``** for everything in-tree so `dune runtest` and Nix checks stay
  fast.
* **Separate executables per file** (`tests (names test_scan test_value)`): each
  file calls `Alcotest.run`, matching Alcotest’s usual “one run per binary”
  style.

## Recommended learning sequence

1. Skim the [README example](https://ocaml.org/p/alcotest/latest/doc/README.html).
2. Run the standalone demo:
   `dune exec -- examples/learning/alcotest/demo.exe`
3. Read `test/unit/test_scan.ml` and relate assertions to issue 001.
4. Read [testing.md](../testing.md) for how unit tests sit beside conformance.

### Check yourself

* What information does a `testable` carry beyond `=`?
* Why would a passing Alcotest suite still allow a failing `lox-conformance` run?
* How does Dune know to execute these binaries during `nix build` when
  `doCheck = true`?
