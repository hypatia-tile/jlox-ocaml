# Testing Strategy

## Categories

| Category | Purpose | How to run |
|----------|---------|------------|
| Unit (Alcotest) | Lexer edge cases, value printing, truthiness | `dune runtest` / package `doCheck` |
| Conformance | jlox-compatible Lox semantics | `lox-conformance vendor/craftinginterpreters-tests $(which lox)` |
| Flake checks | Reproducible gate | `nix flake check` |

## Conformance suite

Vendored from
[munificent/craftinginterpreters](https://github.com/munificent/craftinginterpreters)
revision `4a840f70f69c6ddd17cfef4f6964f8e1bcd8c3d4` under
`vendor/craftinginterpreters-tests`.

The OCaml harness understands:

* `// expect: …`
* `// Error…` / `// [line N] Error…` (and `[java line N]` / `[c line N]`)
* `// expect runtime error: …`

Skip set mirrors the official **jlox** suite: `scanning/`, `expressions/`,
`limit/`, `benchmark/`, and `number/nan_equality.lox`.

### Verified result (x86_64-linux)

```
Passed: 239  Failed: 0  Total: 239
```

## Relation to semantics

Conformance tests assert observable behavior (prints, diagnostics, exit codes).
Unit tests lock invariants that suite annotations do not state directly, notably
tokenization of `123.` / `123.foo` ([issue 001](issues/001-number-dot-backtracking.md)).

## Honesty

Expected outputs in vendored tests are not modified to hide defects. Additional
skips beyond the jlox set must be listed in [limitations.md](limitations.md).
