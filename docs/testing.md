# Testing Strategy

## Categories

| Category | Purpose | Location |
|----------|---------|----------|
| Unit (Alcotest) | Parser fragments, environments, value printing, harness annotation parsing | `test/unit` |
| Conformance | Language semantics vs official Lox programs | `vendor/craftinginterpreters-tests` via OCaml harness |
| Flake checks | Reproducible gate: package build + tests | `nix flake check` |

## Relation to language semantics

Conformance tests encode observable behavior: printed values, compile diagnostics,
runtime errors, and process exit codes. Passing them is evidence of jlox-compatible
Lox semantics, not of internal structural parity with jlox.

Unit tests cover invariants that are awkward to observe from `.lox` files alone
(for example map depths after resolution, or pure parsing of a snippet).

## Running tests

```bash
nix develop
dune runtest          # unit tests once present

nix flake check       # package + configured checks
```

Conformance invocation (once the harness exists):

```bash
dune exec -- lox_conformance vendor/craftinginterpreters-tests
```

## Skip policy

Aligned with the official `jlox` suite:

* `test/scanning`, `test/expressions` — chapter tooling, not full interpreter
* `test/limit/*` — clox VM limits
* `test/number/nan_equality.lox` — Java NaN equality quirk

Any additional skips must be listed in [limitations.md](limitations.md) with
rationale.

## Honesty

* Do not edit expected output in vendored tests to hide interpreter bugs.
* Distinguish implemented, verified, unverified, and deferred behavior in status
  docs and the final report.

## Current status

At environment bootstrap, only a placeholder package build check exists. Unit and
conformance harnesses land with their milestones.
