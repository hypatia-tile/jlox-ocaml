# ADR 0004: OCaml conformance harness over vendored official tests

* Status: Accepted
* Date: 2026-12-09
* Related: `test/conformance`, `vendor/craftinginterpreters-tests`

## Context

Crafting Interpreters ships a Dart test runner (`tool/bin/test.dart`) and a large
`.lox` suite. Using Dart inside the Nix flake would pull another toolchain and
complicate `nix flake check`. The educational value lies in the Lox programs and
their annotations, not in reimplementing Dart.

## Decision

* Vendor the official `test/` tree (with attribution and upstream revision).
* Implement an OCaml harness that parses the same expectation comments and checks
  stdout, stderr, and exit codes.
* Default skip set mirrors the official `jlox` suite (early chapter tests, VM
  limit tests, `nan_equality.lox`).

## Alternatives considered

1. **Require Dart in the flake and call `test.dart`** — faithful runner, heavier
   environment, extra failure modes unrelated to the interpreter.
2. **Rewrite tests as Alcotest cases** — loses upstream parity and update path.
3. **OCaml harness + vendored tests (selected)** — keeps conformance data
   authoritative while staying inside the OCaml/Nix toolchain.

## Consequences

* Harness bugs can falsely fail/pass tests; unit-test the harness parsers.
* Upstream suite updates are deliberate vendor refreshes.
* Skip decisions must be documented when they differ from jlox.

## Revisit when

Maintaining annotation parity becomes burdensome; then consider adding Dart as an
optional check, not a required one.
